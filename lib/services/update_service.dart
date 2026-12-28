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
    final uri = Uri.tryParse(apkUrl);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      throw UpdateException('更新下載網址無效');
    }
    return UpdateManifest(
      versionCode: versionCode.toInt(),
      versionName: versionName,
      apkUrl: apkUrl,
    );
  }
}

class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<UpdateManifest> fetchManifest(String manifestUrl) async {
    final uri = Uri.tryParse(manifestUrl.trim());
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      throw UpdateException('請先設定有效的更新網址');
    }
    final response = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw UpdateException('檢查更新失敗（${response.statusCode}）');
    }
    return UpdateManifest.parse(response.body);
  }

  Future<List<int>> downloadApk(String apkUrl) async {
    final uri = Uri.parse(apkUrl);
    final response = await _client.get(uri).timeout(const Duration(minutes: 3));
    if (response.statusCode != 200) {
      throw UpdateException('下載更新失敗（${response.statusCode}）');
    }
    if (response.bodyBytes.length < 1024) {
      throw UpdateException('下載的更新檔太小，已取消安裝');
    }
    return response.bodyBytes;
  }
}
