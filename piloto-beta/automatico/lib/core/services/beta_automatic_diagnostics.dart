import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:system_info2/system_info2.dart';

import '../constants/app_config.dart';
import 'beta_consent_store.dart';
import 'beta_diagnostics_service.dart';

enum BetaAutomaticOutcome { startupOk, downloadOk, downloadError }

typedef BetaSendAttempt = ({Future<bool> result, void Function() cancel});
typedef BetaSend = BetaSendAttempt Function(BetaDiagnostic, String);

/// Explicit opt-in. Only the invitation is stored in the OS credential store.
class BetaAutomaticDiagnostics extends ChangeNotifier {
  BetaAutomaticDiagnostics({
    required this.send,
    required this.makeReport,
    this.retryDelay = const Duration(seconds: 5),
    this.minimumInterval = const Duration(minutes: 1),
    this.elapsedOverride,
    this.consentStore,
  });

  static const _endpoint = String.fromEnvironment('DULCENAV_BETA_ENDPOINT');
  static final instance = BetaAutomaticDiagnostics(
    consentStore: SecureBetaConsentStore(),
    send: (report, invite) {
      final endpoint = Uri.tryParse(_endpoint);
      if (endpoint == null ||
          !BetaDiagnosticsClient.trustedEndpoint(endpoint)) {
        return (result: Future.value(false), cancel: () {});
      }
      final client = http.Client();
      return (
        result: BetaDiagnosticsClient(client, endpoint).send(report, invite),
        cancel: client.close,
      );
    },
    makeReport: (outcome) => BetaDiagnostic(
      appVersion: const String.fromEnvironment('DULCENAV_DISPLAY_VERSION',
          defaultValue: AppConfig.appVersion),
      os: Platform.operatingSystem,
      ramBucket: _cachedRamBucket,
      screen:
          outcome == BetaAutomaticOutcome.startupOk ? 'startup' : 'downloads',
      eventType: switch (outcome) {
        BetaAutomaticOutcome.startupOk => 'startup_ok',
        BetaAutomaticOutcome.downloadOk => 'download_ok',
        BetaAutomaticOutcome.downloadError => 'error',
      },
    ),
  );

  final BetaSend send;
  final BetaConsentStore? consentStore;
  final BetaDiagnostic Function(BetaAutomaticOutcome) makeReport;
  final Duration retryDelay, minimumInterval;
  final Duration Function()? elapsedOverride;
  final _clock = Stopwatch()..start();
  Duration? _lastAttempt;
  Duration get _elapsed => elapsedOverride?.call() ?? _clock.elapsed;
  static final _cachedRamBucket = _ramBucket();
  final _queue = Queue<BetaDiagnostic>();
  String? _invite;
  int _generation = 0;
  Timer? _retry;
  bool _sending = false;
  void Function()? _cancel;
  bool get enabled => _invite != null;

  int? get consentGeneration => enabled ? _generation : null;

  void recordForConsent(int? consent, BetaAutomaticOutcome outcome) {
    if (consent != null && consent == consentGeneration) record(outcome);
  }

  static String _ramBucket() {
    try {
      final bytes = SysInfo.getTotalPhysicalMemory();
      if (bytes <= 0) return 'unknown';
      final gb = bytes / (1024 * 1024 * 1024);
      return gb < 4
          ? 'under4'
          : gb < 8
              ? '4to7'
              : gb < 16
                  ? '8to15'
                  : '16plus';
    } catch (_) {
      return 'unknown';
    }
  }

  static bool get available {
    final endpoint = Uri.tryParse(_endpoint);
    return (Platform.isWindows || Platform.isAndroid) &&
        endpoint != null &&
        BetaDiagnosticsClient.trustedEndpoint(endpoint);
  }

  bool _restorationStarted = false;

  Future<void> restore() async {
    if (_restorationStarted) return;
    _restorationStarted = true;
    final generation = _generation;
    try {
      final invite = await consentStore?.load();
      if (generation != _generation || invite == null) return;
      if (enable(invite)) record(BetaAutomaticOutcome.startupOk);
    } catch (_) {
      // Storage inaccessible: fail closed. Do not report or print secrets.
    }
  }

  Future<bool> enablePersisted(String invite) async {
    final store = consentStore;
    if (store == null || !BetaDiagnosticsClient.validInvite(invite))
      return false;
    disable();
    final generation = _generation;
    try {
      await store.save(invite);
      return generation == _generation && enable(invite);
    } catch (_) {
      return false;
    }
  }

  Future<bool> disablePersisted() async {
    disable();
    try {
      await consentStore?.clear();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool enable(String invite) {
    if (!BetaDiagnosticsClient.validInvite(invite)) return false;
    disable();
    _invite = invite;
    notifyListeners();
    return true;
  }

  void disable() {
    _generation++;
    final wasEnabled = enabled;
    _invite = null;
    _queue.clear();
    _retry?.cancel();
    _retry = null;
    _cancel?.call();
    _cancel = null;
    _sending = false;
    if (wasEnabled) notifyListeners();
  }

  void record(BetaAutomaticOutcome outcome) {
    if (!enabled || _queue.length >= 8) return;
    try {
      _queue.add(makeReport(outcome));
    } catch (_) {
      return;
    }
    unawaited(_drain());
  }

  Future<void> _drain({bool retry = false}) async {
    final invite = _invite;
    if (invite == null || _sending || _retry != null || _queue.isEmpty) return;
    final previous = _lastAttempt;
    if (previous != null) {
      final delay = minimumInterval - (_elapsed - previous);
      if (delay > Duration.zero) {
        _retry = Timer(delay, () {
          _retry = null;
          unawaited(_drain(retry: retry));
        });
        return;
      }
    }
    _lastAttempt = _elapsed;
    final generation = _generation;
    _sending = true;
    bool sent = false;
    try {
      final attempt = send(_queue.first, invite);
      _cancel = attempt.cancel;
      sent = await attempt.result;
    } catch (_) {
      // Silent, bounded retry. No diagnostic details go into app logs.
    } finally {
      if (generation == _generation) {
        _cancel?.call();
        _cancel = null;
        _sending = false;
      }
    }
    if (generation != _generation) return;
    if (!sent && !retry) {
      _retry = Timer(retryDelay, () {
        _retry = null;
        unawaited(_drain(retry: true));
      });
      return;
    }
    _queue.removeFirst();
    await _drain();
  }
}
