import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'link_parser.dart';

class ReceivedLinkEvent {
  const ReceivedLinkEvent({required this.url, required this.fromAddress});

  final String url;
  final String fromAddress;
}

class LinkReceiver {
  LinkReceiver({required this.pinProvider});

  final String Function() pinProvider;
  final _events = StreamController<ReceivedLinkEvent>.broadcast();
  final _sessions = <String, DateTime>{};
  final _failures = <String, _FailureState>{};

  HttpServer? _server;
  String? lastError;
  int port = 8787;

  Stream<ReceivedLinkEvent> get events => _events.stream;
  bool get isRunning => _server != null;

  Future<List<String>> localUrls() async {
    final urls = <String>[];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );
      for (final interface in interfaces) {
        for (final address in interface.addresses) {
          if (address.isLoopback) {
            continue;
          }
          urls.add('http://${address.address}:$port');
        }
      }
    } catch (_) {
      // Head units without a usable network interface simply have no URL.
    }
    return rankReceiverUrls(urls);
  }

  Future<void> start() async {
    if (_server != null) {
      return;
    }
    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, port, shared: true);
      lastError = null;
      _server!.listen(_handle, onError: (Object error) {
        lastError = '接收服務發生錯誤';
      });
    } catch (error) {
      lastError = '無法啟動連結接收（連接埠 $port）';
      _server = null;
    }
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Future<void> dispose() async {
    await stop();
    await _events.close();
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      final path = request.uri.path;
      if (request.method == 'GET' && (path == '/' || path == '/index.html')) {
        await _writeHtml(request, _pageHtml());
        return;
      }
      if (request.method == 'POST' && path == '/unlock') {
        await _unlock(request);
        return;
      }
      if (request.method == 'POST' && path == '/send') {
        await _send(request);
        return;
      }
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {}
    }
  }

  Future<void> _unlock(HttpRequest request) async {
    final ip = request.connectionInfo?.remoteAddress.address ?? 'unknown';
    if (_isLocked(ip)) {
      await _writeJson(request, HttpStatus.tooManyRequests, {
        'ok': false,
        'message': '嘗試次數過多，請稍後再試',
      });
      return;
    }

    final body = await utf8.decoder.bind(request).join();
    final pin = _readField(request, body, 'pin');
    if (pin != pinProvider()) {
      _recordFailure(ip);
      await _writeJson(request, HttpStatus.unauthorized, {
        'ok': false,
        'message': 'PIN 不正確',
      });
      return;
    }

    _failures.remove(ip);
    final token = _newToken();
    _sessions[token] = DateTime.now().add(const Duration(hours: 12));
    request.response.cookies.add(
      Cookie('mazda3_session', token)
        ..httpOnly = true
        ..path = '/',
    );
    await _writeJson(request, HttpStatus.ok, {'ok': true});
  }

  Future<void> _send(HttpRequest request) async {
    if (!_authorized(request)) {
      await _writeJson(request, HttpStatus.unauthorized, {
        'ok': false,
        'message': '請先輸入車機上的 PIN',
      });
      return;
    }

    final body = await utf8.decoder.bind(request).join();
    final url = _readField(request, body, 'url');
    try {
      parseVideoLink(url);
    } on LinkParseException catch (error) {
      await _writeJson(request, HttpStatus.badRequest, {
        'ok': false,
        'message': error.message,
      });
      return;
    }

    _events.add(
      ReceivedLinkEvent(
        url: url.trim(),
        fromAddress: request.connectionInfo?.remoteAddress.address ?? '',
      ),
    );
    await _writeJson(request, HttpStatus.ok, {
      'ok': true,
      'message': '已送到車機',
    });
  }

  bool _authorized(HttpRequest request) {
    final cookie = request.cookies.where((item) => item.name == 'mazda3_session');
    if (cookie.isEmpty) {
      return false;
    }
    final token = cookie.first.value;
    final expiry = _sessions[token];
    if (expiry == null || expiry.isBefore(DateTime.now())) {
      _sessions.remove(token);
      return false;
    }
    return true;
  }

  bool _isLocked(String ip) {
    final state = _failures[ip];
    if (state == null) {
      return false;
    }
    if (state.lockedUntil != null && state.lockedUntil!.isAfter(DateTime.now())) {
      return true;
    }
    if (state.lockedUntil != null && state.lockedUntil!.isBefore(DateTime.now())) {
      _failures.remove(ip);
    }
    return false;
  }

  void _recordFailure(String ip) {
    final state = _failures.putIfAbsent(ip, _FailureState.new);
    state.count += 1;
    if (state.count >= 5) {
      state.lockedUntil = DateTime.now().add(const Duration(seconds: 60));
    }
  }

  String _readField(HttpRequest request, String body, String name) {
    final contentType = request.headers.contentType?.mimeType ?? '';
    if (contentType.contains('application/json')) {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded[name] is String) {
        return decoded[name] as String;
      }
    }
    return Uri.splitQueryString(body)[name] ?? '';
  }

  String _newToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  Future<void> _writeHtml(HttpRequest request, String html) async {
    request.response.headers.contentType = ContentType.html;
    request.response.write(html);
    await request.response.close();
  }

  Future<void> _writeJson(
    HttpRequest request,
    int status,
    Map<String, Object?> body,
  ) async {
    request.response.statusCode = status;
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(body));
    await request.response.close();
  }

  String _pageHtml() {
    return '''
<!DOCTYPE html>
<html lang="zh-Hant">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>傳送到客製化座艙</title>
  <style>
    body { font-family: sans-serif; background:#0b1220; color:#e8eefc; margin:0; padding:24px; }
    h1 { font-size: 28px; }
    p { line-height: 1.5; color:#b7c3dc; }
    input, button { font-size: 20px; width: 100%; box-sizing: border-box; margin: 8px 0; padding: 14px; border-radius: 12px; border: 0; }
    button { background:#c41230; color:white; font-weight:700; }
    .card { max-width: 520px; margin: 0 auto; background:#152238; padding: 20px; border-radius: 18px; }
    .msg { min-height: 28px; color:#ffd27a; }
  </style>
</head>
<body>
  <div class="card">
    <h1>傳送到車機</h1>
    <p>請先確認手機與車機在同一個 Wi-Fi，或車機已連上這支手機的熱點。輸入車機畫面上的 6 位數 PIN 後，即可傳送 YouTube 或影片連結。</p>
    <div id="unlockBox">
      <input id="pin" inputmode="numeric" maxlength="6" placeholder="車機 PIN">
      <button onclick="unlock()">解鎖</button>
    </div>
    <div id="sendBox" style="display:none">
      <input id="url" placeholder="貼上 YouTube 或影片連結">
      <button onclick="sendLink()">傳送到車機</button>
    </div>
    <div class="msg" id="msg"></div>
  </div>
  <script>
    async function unlock() {
      const pin = document.getElementById('pin').value.trim();
      const res = await fetch('/unlock', {
        method: 'POST',
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: 'pin=' + encodeURIComponent(pin)
      });
      const data = await res.json();
      document.getElementById('msg').textContent = data.ok ? '已解鎖，可以傳送連結' : (data.message || '解鎖失敗');
      if (data.ok) {
        document.getElementById('unlockBox').style.display = 'none';
        document.getElementById('sendBox').style.display = 'block';
      }
    }
    async function sendLink() {
      const url = document.getElementById('url').value.trim();
      const res = await fetch('/send', {
        method: 'POST',
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: 'url=' + encodeURIComponent(url)
      });
      const data = await res.json();
      document.getElementById('msg').textContent = data.message || (data.ok ? '已送到車機' : '傳送失敗');
    }
  </script>
</body>
</html>
''';
  }
}

class _FailureState {
  int count = 0;
  DateTime? lockedUntil;
}

/// Prefer a private LAN address a phone on the same Wi-Fi can open.
int receiverUrlLanScore(String url) {
  final host = Uri.tryParse(url)?.host ?? '';
  final parts = host.split('.');
  if (parts.length != 4) {
    return 0;
  }
  final octets = <int>[];
  for (final part in parts) {
    final value = int.tryParse(part);
    if (value == null || value < 0 || value > 255) {
      return 0;
    }
    octets.add(value);
  }
  if (octets[0] == 192 && octets[1] == 168) {
    return 300;
  }
  if (octets[0] == 10) {
    return 200;
  }
  if (octets[0] == 172 && octets[1] >= 16 && octets[1] <= 31) {
    return 100;
  }
  return 10;
}

List<String> rankReceiverUrls(List<String> urls) {
  final ranked = [...urls];
  ranked.sort((a, b) {
    final score = receiverUrlLanScore(b).compareTo(receiverUrlLanScore(a));
    if (score != 0) {
      return score;
    }
    return a.compareTo(b);
  });
  return ranked;
}
