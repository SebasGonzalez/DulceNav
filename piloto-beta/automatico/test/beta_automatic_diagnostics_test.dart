import 'dart:async';

import 'package:dulcenav/core/services/beta_automatic_diagnostics.dart';
import 'package:dulcenav/core/services/beta_diagnostics_service.dart';
import 'package:dulcenav/core/services/beta_consent_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStore implements BetaConsentStore {
  String? invite;
  bool failDeletion = false;
  bool blocked = false;
  @override
  Future<String?> load() async => blocked ? null : invite;
  @override
  Future<void> save(String code) async {
    invite = code;
    blocked = false;
  }

  @override
  Future<void> clear() async {
    blocked = true;
    if (failDeletion) throw StateError('deletion failed');
    invite = null;
  }
}

void main() {
  String invite() => List.filled(64, 'a').join();
  BetaDiagnostic report(BetaAutomaticOutcome outcome) => BetaDiagnostic(
        appVersion: '1.8.1',
        os: 'windows',
        ramBucket: 'unknown',
        screen: 'downloads',
        eventType: outcome == BetaAutomaticOutcome.downloadOk
            ? 'download_ok'
            : 'error',
      );

  test('default off; opt-in sends only events after consent', () async {
    final seen = <BetaDiagnostic>[];
    final automatic = BetaAutomaticDiagnostics(
      send: (report, code) {
        seen.add(report);
        return (result: Future.value(true), cancel: () {});
      },
      makeReport: report,
    );
    automatic.record(BetaAutomaticOutcome.downloadError);
    expect(seen, isEmpty);
    expect(automatic.enable('invalid'), isFalse);
    expect(automatic.enable(invite()), isTrue);
    expect(seen, isEmpty);
    automatic.record(BetaAutomaticOutcome.downloadOk);
    await Future<void>.delayed(Duration.zero);
    expect(seen.single.eventType, 'download_ok');
    automatic.disable();
  });

  test('opt-out cancels pending transport and drops queued reports', () async {
    var calls = 0;
    var cancelled = 0;
    final result = Completer<bool>();
    final automatic = BetaAutomaticDiagnostics(
      send: (report, code) {
        calls++;
        return (
          result: result.future,
          cancel: () {
            cancelled++;
          }
        );
      },
      makeReport: report,
    );
    automatic.enable(invite());
    automatic.record(BetaAutomaticOutcome.downloadOk);
    automatic.record(BetaAutomaticOutcome.downloadError);
    automatic.disable();
    expect(cancelled, 1);
    result.complete(false);
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    expect(automatic.enabled, isFalse);
  });

  test('each report retries at most once with the same event id', () async {
    final sent = <String>[];
    final retrySeen = Completer<void>();
    final automatic = BetaAutomaticDiagnostics(
      send: (report, code) {
        sent.add(report.eventId);
        if (sent.length == 2) retrySeen.complete();
        return (result: Future.value(false), cancel: () {});
      },
      makeReport: report,
      retryDelay: Duration.zero,
      minimumInterval: Duration.zero,
    );
    automatic.enable(invite());
    automatic.record(BetaAutomaticOutcome.downloadError);
    await retrySeen.future.timeout(const Duration(seconds: 2));
    await Future<void>.delayed(Duration.zero);
    expect(sent, hasLength(2));
    expect(sent[1], sent[0]);
    automatic.disable();
  });

  test('cadence sends first event only and stops the timer after opt-out',
      () async {
    var calls = 0;
    final automatic = BetaAutomaticDiagnostics(
      send: (report, code) {
        calls++;
        return (result: Future.value(true), cancel: () {});
      },
      makeReport: report,
      elapsedOverride: () => Duration.zero,
    );
    automatic.enable(invite());
    automatic.record(BetaAutomaticOutcome.downloadOk);
    automatic.record(BetaAutomaticOutcome.downloadError);
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    automatic.disable();
    automatic.enable(invite());
    automatic.record(BetaAutomaticOutcome.downloadOk);
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    automatic.disable();
  });

  test(
      'startup restores only prior durable consent; failed delete blocks restart',
      () async {
    final store = _FakeStore();
    final seen = <BetaAutomaticOutcome>[];
    BetaAutomaticDiagnostics instance() => BetaAutomaticDiagnostics(
          consentStore: store,
          send: (report, code) => (result: Future.value(true), cancel: () {}),
          makeReport: (outcome) {
            seen.add(outcome);
            return report(outcome);
          },
        );
    final firstLaunch = instance();
    await firstLaunch.restore();
    expect(seen, isEmpty);
    expect(await firstLaunch.enablePersisted(invite()), isTrue);
    expect(seen, isEmpty);
    final secondLaunch = instance();
    await secondLaunch.restore();
    await secondLaunch.restore();
    expect(seen, [BetaAutomaticOutcome.startupOk]);
    store.failDeletion = true;
    expect(await secondLaunch.disablePersisted(), isFalse);
    expect(secondLaunch.enabled, isFalse);
    final thirdLaunch = instance();
    await thirdLaunch.restore();
    expect(thirdLaunch.enabled, isFalse);
    expect(seen, hasLength(1));
  });

  test('null or expired consent cannot report a download outcome', () async {
    var calls = 0;
    final automatic = BetaAutomaticDiagnostics(
      send: (report, code) {
        calls++;
        return (result: Future.value(true), cancel: () {});
      },
      makeReport: report,
    );
    final beforeConsent = automatic.consentGeneration;
    automatic.enable(invite());
    final previous = automatic.consentGeneration;
    automatic.disable();
    automatic.enable(invite());
    automatic.recordForConsent(beforeConsent, BetaAutomaticOutcome.downloadOk);
    automatic.recordForConsent(previous, BetaAutomaticOutcome.downloadError);
    expect(calls, 0);
    automatic.recordForConsent(
        automatic.consentGeneration, BetaAutomaticOutcome.downloadOk);
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    automatic.disable();
  });
}
