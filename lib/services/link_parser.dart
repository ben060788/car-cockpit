class ParsedLink {
  const ParsedLink({
    required this.uri,
    required this.kind,
    this.youtubeId,
  });

  final Uri uri;
  final LinkKind kind;
  final String? youtubeId;

  bool get isDirectVideo => kind == LinkKind.directVideo;
  bool get isYoutube => kind == LinkKind.youtube;
}

enum LinkKind { youtube, directVideo, web }

class LinkParseException implements Exception {
  LinkParseException(this.message);
  final String message;

  @override
  String toString() => message;
}

const _directExtensions = {
  '.mp4',
  '.m4v',
  '.webm',
  '.mkv',
  '.mov',
  '.m3u8',
  '.mpd',
  '.3gp',
};

ParsedLink parseVideoLink(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    throw LinkParseException('請輸入連結');
  }
  if (trimmed.length > 2048) {
    throw LinkParseException('連結過長');
  }

  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
    throw LinkParseException('連結格式不正確');
  }
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') {
    throw LinkParseException('只接受 http 或 https 連結');
  }

  final youtubeId = extractYoutubeId(uri);
  if (youtubeId != null) {
    return ParsedLink(uri: uri, kind: LinkKind.youtube, youtubeId: youtubeId);
  }

  final path = uri.path.toLowerCase();
  final isDirect = _directExtensions.any(path.endsWith);
  return ParsedLink(
    uri: uri,
    kind: isDirect ? LinkKind.directVideo : LinkKind.web,
  );
}

String? extractYoutubeId(Uri uri) {
  final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
  if (host == 'youtu.be') {
    final id = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first;
    return _validYoutubeId(id) ? id : null;
  }
  if (host == 'youtube.com' ||
      host == 'm.youtube.com' ||
      host == 'music.youtube.com' ||
      host == 'youtube-nocookie.com') {
    if (uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'embed') {
      final id = uri.pathSegments.length > 1 ? uri.pathSegments[1] : '';
      return _validYoutubeId(id) ? id : null;
    }
    if (uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'shorts') {
      final id = uri.pathSegments.length > 1 ? uri.pathSegments[1] : '';
      return _validYoutubeId(id) ? id : null;
    }
    final id = uri.queryParameters['v'];
    if (id != null && _validYoutubeId(id)) {
      return id;
    }
  }
  return null;
}

bool _validYoutubeId(String id) => RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id);

String youtubeEmbedUrl(String id) =>
    'https://www.youtube-nocookie.com/embed/$id?autoplay=1&rel=0&playsinline=1';
