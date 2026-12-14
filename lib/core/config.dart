/// App-wide configuration.
///
/// The Supabase URL and publishable key are safe to ship in the client:
/// access is enforced by row-level security on the server.
abstract final class AppConfig {
  /// Placeholder until the final app name is chosen.
  static const appName = 'Masjid Connect';

  static const supabaseUrl = 'https://unuvssrwprfwjvidzlcf.supabase.co';
  static const supabasePublishableKey =
      'sb_publishable_OPdCOFNCluhA2Z2tmyFsrA_0hG7OGQS';

  static const mediaBucket = 'mosque-media';

  /// GitHub repository ("owner/name") whose Releases deliver app updates.
  /// Each release is tagged like `v1.2.0` and has the Android APK attached.
  /// The repository must be public for the app to read its releases.
  static const updateRepo = String.fromEnvironment('UPDATE_REPO');

  /// How often the app checks for updates in the background.
  static const updateCheckInterval = Duration(hours: 6);
}
