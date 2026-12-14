import 'dart:convert';

import 'package:http/http.dart' as http;

/// A release published on GitHub.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.tag,
    required this.pageUrl,
    this.title,
    this.notes,
    this.apkUrl,
    this.apkSize,
    this.publishedAt,
  });

  factory AppRelease.fromGitHub(Map<String, dynamic> j) {
    final tag = j['tag_name'] as String? ?? '';
    final assets = (j['assets'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final apk = assets
        .where(
          (a) => (a['name'] as String? ?? '').toLowerCase().endsWith('.apk'),
        )
        .firstOrNull;
    return AppRelease(
      version: AppVersion.parse(tag),
      tag: tag,
      pageUrl: j['html_url'] as String? ?? '',
      title: j['name'] as String?,
      notes: j['body'] as String?,
      apkUrl: apk?['browser_download_url'] as String?,
      apkSize: apk?['size'] as int?,
      publishedAt: j['published_at'] == null
          ? null
          : DateTime.tryParse(j['published_at'] as String),
    );
  }

  final AppVersion version;
  final String tag;
  final String pageUrl;
  final String? title;
  final String? notes;
  final String? apkUrl;
  final int? apkSize;
  final DateTime? publishedAt;
}

/// Semantic version (major.minor.patch); build numbers are ignored.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  /// Accepts "v1.2.3", "1.2.3", "1.2.3+4" or "1.2".
  factory AppVersion.parse(String raw) {
    final cleaned = raw
        .trim()
        .replaceFirst(RegExp('^[vV]'), '')
        .split(RegExp('[+-]'))[0];
    final parts = cleaned.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    while (parts.length < 3) {
      parts.add(0);
    }
    return AppVersion(parts[0], parts[1], parts[2]);
  }

  final int major;
  final int minor;
  final int patch;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

sealed class UpdateCheckResult {
  const UpdateCheckResult();
}

final class UpdateAvailable extends UpdateCheckResult {
  const UpdateAvailable(this.release);
  final AppRelease release;
}

final class UpToDate extends UpdateCheckResult {
  const UpToDate();
}

/// No update source configured for this build.
final class UpdatesNotConfigured extends UpdateCheckResult {
  const UpdatesNotConfigured();
}

class UpdateCheckException implements Exception {
  const UpdateCheckException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Reads the latest release of a GitHub repository.
class UpdateService {
  UpdateService({required this.repo, http.Client? client})
    : _client = client ?? http.Client();

  final String repo;
  final http.Client _client;

  Future<UpdateCheckResult> check(AppVersion current) async {
    if (!RegExp(r'^[\w.-]+/[\w.-]+$').hasMatch(repo)) {
      return const UpdatesNotConfigured();
    }
    final http.Response res;
    try {
      res = await _client
          .get(
            Uri.https('api.github.com', '/repos/$repo/releases/latest'),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'X-GitHub-Api-Version': '2022-11-28',
            },
          )
          .timeout(const Duration(seconds: 15));
    } on Object {
      throw const UpdateCheckException(
        'Could not reach the update server. Check your connection.',
      );
    }
    if (res.statusCode == 404) return const UpToDate(); // no releases yet
    if (res.statusCode == 403 || res.statusCode == 429) {
      throw const UpdateCheckException(
        'Too many update checks right now. Try again in a little while.',
      );
    }
    if (res.statusCode != 200) {
      throw UpdateCheckException(
        'Update check failed (${res.statusCode}). Try again later.',
      );
    }
    final release = AppRelease.fromGitHub(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
    return release.version > current
        ? UpdateAvailable(release)
        : const UpToDate();
  }
}
