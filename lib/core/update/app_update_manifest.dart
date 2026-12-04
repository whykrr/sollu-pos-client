/// Model metadata pembaruan aplikasi yang dibaca dari `windows/latest.json` di Cloudflare R2.
class AppUpdateManifest {
  final String version;
  final int buildNumber;
  final String tag;
  final String url;
  final String sha256;
  final String? releasedAt;
  final String? releaseNotes;

  const AppUpdateManifest({
    required this.version,
    required this.buildNumber,
    required this.tag,
    required this.url,
    required this.sha256,
    this.releasedAt,
    this.releaseNotes,
  });

  factory AppUpdateManifest.fromJson(Map<String, dynamic> json) {
    final version = (json['version'] ?? '').toString().trim();
    final url = (json['url'] ?? '').toString().trim();
    final sha256 = (json['sha256'] ?? '').toString().trim().toLowerCase();

    if (version.isEmpty || url.isEmpty || sha256.isEmpty) {
      throw const FormatException(
        'Manifest pembaruan tidak valid: version, url, atau sha256 kosong.',
      );
    }

    return AppUpdateManifest(
      version: version,
      buildNumber: int.tryParse((json['build_number'] ?? '0').toString()) ?? 0,
      tag: (json['tag'] ?? 'v$version').toString().trim(),
      url: url,
      sha256: sha256,
      releasedAt: json['released_at']?.toString(),
      releaseNotes: json['release_notes']?.toString(),
    );
  }

  /// Mengembalikan `true` jika manifest ini lebih baru dibanding versi aplikasi saat ini.
  bool isNewerThan(String currentVersion, String currentBuildNumber) {
    final remoteParts = _parseSemVer(version);
    final localParts = _parseSemVer(currentVersion);

    for (var i = 0; i < 3; i++) {
      if (remoteParts[i] > localParts[i]) return true;
      if (remoteParts[i] < localParts[i]) return false;
    }

    final localBuild = int.tryParse(currentBuildNumber.trim()) ?? 0;
    return buildNumber > localBuild;
  }

  static List<int> _parseSemVer(String raw) {
    final clean = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
    final segments = clean.split('-').first.split('.');
    return List<int>.generate(3, (index) {
      if (index >= segments.length) return 0;
      return int.tryParse(segments[index]) ?? 0;
    });
  }
}
