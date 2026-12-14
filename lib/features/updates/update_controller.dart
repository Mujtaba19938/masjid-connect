import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config.dart';
import '../../services/app_update.dart';

enum UpdatePhase { idle, checking, downloading, installing }

@immutable
class UpdateState {
  const UpdateState({
    required this.current,
    this.phase = UpdatePhase.idle,
    this.available,
    this.configured = true,
    this.lastChecked,
    this.error,
    this.progress,
    this.dismissedTag,
  });

  final AppVersion current;
  final UpdatePhase phase;

  /// Newer release, if one was found.
  final AppRelease? available;

  /// False when this build has no update repository set.
  final bool configured;
  final DateTime? lastChecked;
  final String? error;

  /// Download progress 0–1 while [UpdatePhase.downloading].
  final double? progress;

  /// Release the user hid the in-app banner for.
  final String? dismissedTag;

  bool get busy => phase != UpdatePhase.idle;
  bool get showBanner =>
      available != null && available!.tag != dismissedTag && !busy;

  UpdateState copyWith({
    UpdatePhase? phase,
    AppRelease? Function()? available,
    bool? configured,
    DateTime? lastChecked,
    String? Function()? error,
    double? Function()? progress,
    String? dismissedTag,
  }) => UpdateState(
    current: current,
    phase: phase ?? this.phase,
    available: available == null ? this.available : available(),
    configured: configured ?? this.configured,
    lastChecked: lastChecked ?? this.lastChecked,
    error: error == null ? this.error : error(),
    progress: progress == null ? this.progress : progress(),
    dismissedTag: dismissedTag ?? this.dismissedTag,
  );
}

final updateServiceProvider = Provider<UpdateService>(
  (ref) => UpdateService(repo: AppConfig.updateRepo),
);

/// Single owner of the update flow: background checks, manual checks,
/// download + install.
class UpdateController extends AsyncNotifier<UpdateState> {
  Timer? _timer;
  StreamSubscription<OtaEvent>? _download;

  @override
  Future<UpdateState> build() async {
    ref.onDispose(() {
      _timer?.cancel();
      _download?.cancel();
    });
    final info = await PackageInfo.fromPlatform();
    final initial = UpdateState(current: AppVersion.parse(info.version));
    // Check shortly after launch, then periodically.
    Future<void>.delayed(const Duration(seconds: 3), check);
    _timer = Timer.periodic(AppConfig.updateCheckInterval, (_) => check());
    return initial;
  }

  /// Asks GitHub for the latest release. Errors are kept in state so the
  /// settings screen can show them; background checks stay quiet.
  Future<void> check() async {
    final s = state.value;
    if (s == null || s.busy) return;
    state = AsyncData(
      s.copyWith(phase: UpdatePhase.checking, error: () => null),
    );
    try {
      final result = await ref.read(updateServiceProvider).check(s.current);
      final now = DateTime.now();
      state = AsyncData(switch (result) {
        UpdateAvailable(:final release) => s.copyWith(
          phase: UpdatePhase.idle,
          available: () => release,
          lastChecked: now,
          error: () => null,
        ),
        UpToDate() => s.copyWith(
          phase: UpdatePhase.idle,
          available: () => null,
          lastChecked: now,
          error: () => null,
        ),
        UpdatesNotConfigured() => s.copyWith(
          phase: UpdatePhase.idle,
          configured: false,
          lastChecked: now,
        ),
      });
    } on UpdateCheckException catch (e) {
      state = AsyncData(
        s.copyWith(phase: UpdatePhase.idle, error: () => e.message),
      );
    }
  }

  void dismissBanner() {
    final s = state.value;
    if (s?.available == null) return;
    state = AsyncData(s!.copyWith(dismissedTag: s.available!.tag));
  }

  /// Android: downloads the APK and opens the system installer.
  /// Other platforms can't self-install, so the release page is opened.
  Future<void> install() async {
    final s = state.value;
    final release = s?.available;
    if (s == null || release == null || s.busy) return;

    final canSelfInstall =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        release.apkUrl != null;
    if (!canSelfInstall) {
      await launchUrl(
        Uri.parse(release.pageUrl),
        mode: LaunchMode.externalApplication,
      );
      return;
    }

    state = AsyncData(
      s.copyWith(
        phase: UpdatePhase.downloading,
        progress: () => 0,
        error: () => null,
      ),
    );
    await _download?.cancel();
    _download = OtaUpdate()
        .execute(
          release.apkUrl!,
          destinationFilename: 'update-${release.tag}.apk',
        )
        .listen(
          (event) => _onEvent(event, s),
          onError: (Object e) => _fail(s, 'Download failed. Try again.'),
        );
  }

  void _onEvent(OtaEvent e, UpdateState base) {
    final current = state.value ?? base;
    switch (e.status) {
      case OtaStatus.DOWNLOADING:
        final pct = double.tryParse(e.value ?? '') ?? 0;
        state = AsyncData(
          current.copyWith(
            phase: UpdatePhase.downloading,
            progress: () => (pct / 100).clamp(0, 1),
          ),
        );
      case OtaStatus.INSTALLING:
        state = AsyncData(
          current.copyWith(phase: UpdatePhase.installing, progress: () => 1),
        );
      case OtaStatus.INSTALLATION_DONE:
        state = AsyncData(
          current.copyWith(phase: UpdatePhase.idle, progress: () => null),
        );
      case OtaStatus.CANCELED:
        state = AsyncData(
          current.copyWith(phase: UpdatePhase.idle, progress: () => null),
        );
      case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
        _fail(
          base,
          'Allow "Install unknown apps" for this app in Android settings, '
          'then try again.',
        );
      case OtaStatus.ALREADY_RUNNING_ERROR:
        break;
      case OtaStatus.DOWNLOAD_ERROR ||
          OtaStatus.CHECKSUM_ERROR ||
          OtaStatus.INSTALLATION_ERROR ||
          OtaStatus.INTERNAL_ERROR:
        _fail(base, 'The update could not be installed. Try again.');
    }
  }

  void _fail(UpdateState base, String message) {
    final current = state.value ?? base;
    state = AsyncData(
      current.copyWith(
        phase: UpdatePhase.idle,
        progress: () => null,
        error: () => message,
      ),
    );
  }
}

final updateControllerProvider =
    AsyncNotifierProvider<UpdateController, UpdateState>(UpdateController.new);
