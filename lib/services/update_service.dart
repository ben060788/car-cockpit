import 'dart:convert';

import 'package:http/http.dart' as http;

class UpdateException implements Exception {
  UpdateException(this.message);
  final String message;

  @override
  String toString() => message;
}

class UpdateManifest {
  const UpdateManifest({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
  });

  final int versionCode;
  final String versionName;
  final String apkUrl;

  factory UpdateManifest.parse(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw UpdateException('更新資料格式不正確');
    }
    final versionCode = decoded['versionCode'];
    final versionName = decoded['versionName'];
    final apkUrl = decoded['apkUrl'];
    if (versionCode is! num || versionName is! String || apkUrl is! String) {
      throw UpdateException('更新資料缺少版本或下載網址');
    }
    return UpdateManifest(
      versionCode: versionCode.toInt(),
      versionName: versionName,
      apkUrl: _requireHttpUrl(apkUrl),
    );
  }

  factory UpdateManifest.fromGithubRelease(Map<String, dynamic> release) {
    final apkUrl = githubApkDownloadUrl(release);
    if (apkUrl == null) {
      throw UpdateException('最新 Release 沒有 APK');
    }
    final body = release['body'] as String? ?? '';
    final codeMatch = RegExp(r'versionCode\s*[:=]\s*(\d+)').firstMatch(body);
    final tag = (release['tag_name'] as String? ?? '').replaceFirst(RegExp(r'^v'), '');
    if (codeMatch == null) {
      throw UpdateException('Release 說明缺少 versionCode');
    }
    return UpdateManifest(
      versionCode: int.parse(codeMatch.group(1)!),
      versionName: tag.isEmpty ? codeMatch.group(1)! : tag,
      apkUrl: apkUrl,
    );
  }
}

String? githubAssetDownloadUrl(Map<String, dynamic> release, String fileName) {
  final assets = release['assets'];
  if (assets is! List) {
    return null;
  }
  final wanted = fileName.toLowerCase();
  for (final asset in assets.whereType<Map>()) {
    final name = (asset['name'] as String? ?? '').toLowerCase();
    if (name == wanted) {
      final url = asset['browser_download_url'] as String? ?? '';
      return url.isEmpty ? null : _requireHttpUrl(url);
    }
  }
  return null;
}

String? githubApkDownloadUrl(Map<String, dynamic> release) {
  final named = githubAssetDownloadUrl(release, 'mazda3-cockpit.apk');
  if (named != null) {
    return named;
  }
  final assets = release['assets'];
  if (assets is! List) {
    return null;
  }
  for (final asset in assets.whereType<Map>()) {
    final name = (asset['name'] as String? ?? '').toLowerCase();
    if (name.endsWith('.apk')) {
      final url = asset['browser_download_url'] as String? ?? '';
      if (url.isNotEmpty) {
        return _requireHttpUrl(url);
      }
    }
  }
  return null;
}

String _requireHttpUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
    throw UpdateException('更新下載網址無效');
  }
  return url;
}

class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  static const githubOwner = 'dxcncccteam';
  static const githubRepo = 'mazda3-cockpit';
  static const githubLatestReleaseUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  final http.Client _client;

  static const _githubHeaders = {
    'Accept': 'application/vnd.github+json',
    'User-Agent': 'Mazda3Cockpit',
  };

  static const _downloadHeaders = {
    'User-Agent': 'Mazda3Cockpit',
  };

  Future<UpdateManifest> fetchLatest({String overrideUrl = ''}) async {
    final custom = overrideUrl.trim();
    if (custom.isNotEmpty) {
      return fetchManifest(custom);
    }
    return fetchGithubLatest();
  }

  Future<UpdateManifest> fetchGithubLatest() async {
    final response = await _client
        .get(Uri.parse(githubLatestReleaseUrl), headers: _githubHeaders)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 404) {
      throw UpdateException('GitHub 上還沒有可下載的 Release');
    }
    if (response.statusCode == 403) {
      throw UpdateException('GitHub 暫時無法檢查更新，請稍後再試');
    }
    if (response.statusCode != 200) {
      throw UpdateException('檢查 GitHub 更新失敗（${response.statusCode}）');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw UpdateException('GitHub Release 格式不正確');
    }
    final updateUrl = githubAssetDownloadUrl(decoded, 'update.json');
    if (updateUrl != null) {
      try {
        return await fetchManifest(updateUrl);
      } on UpdateException {
        // Fall through to the APK asset when update.json cannot be read.
      }
    }
    return UpdateManifest.fromGithubRelease(decoded);
  }

  Future<UpdateManifest> fetchManifest(String manifestUrl) async {
    final uri = Uri.tryParse(manifestUrl.trim());
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      throw UpdateException('請先設定有效的更新網址');
    }
    final response = await _client
        .get(uri, headers: _downloadHeaders)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw UpdateException('檢查更新失敗（${response.statusCode}）');
    }
    return UpdateManifest.parse(response.body);
  }

  Future<List<int>> downloadApk(String apkUrl) async {
    final uri = Uri.parse(apkUrl);
    final response = await _client
        .get(uri, headers: _downloadHeaders)
        .timeout(const Duration(minutes: 3));
    if (response.statusCode != 200) {
      throw UpdateException('下載更新失敗（${response.statusCode}）');
    }
    final bytes = response.bodyBytes;
    if (bytes.length < 1024) {
      throw UpdateException('下載的更新檔太小，已取消安裝');
    }
    if (bytes.length < 2 || bytes[0] != 0x50 || bytes[1] != 0x4b) {
      throw UpdateException('下載的更新檔不是有效的 APK');
    }
    return bytes;
  }
}
