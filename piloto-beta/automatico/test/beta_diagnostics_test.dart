import 'dart:convert';
import 'package:dulcenav/ui/screens/beta_diagnostics_screen.dart';
import 'package:flutter/material.dart';
import 'package:dulcenav/core/services/beta_diagnostics_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final endpoint = Uri.parse('https://script.google.com/macros/s/pilot/exec');
  final code = List.filled(64, 'a').join();
  final report = BetaDiagnostic(
    appVersion: '1.8.2-alpha.3',
    os: 'windows',
    ramBucket: '8to15',
    screen: 'settings',
    eventType: 'settings_ok',
  );

  test(
    'only fixed diagnostic fields; no code on Google response redirect',
    () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        if (calls == 1) {
          expect(request.method, 'POST');
          expect(request.url, endpoint);
          final fields = jsonDecode(request.body) as Map;
          expect(fields.keys.toSet(), {...report.fields().keys, 'invite_code'});
          expect(fields['invite_code'], code);
          return http.Response(
            '',
            302,
            headers: {
              'location':
                  'https://script.googleusercontent.com/macros/echo?key=test',
            },
          );
        }
        expect(request.method, 'GET');
        expect(request.body, isEmpty);
        return http.Response('{"ok":true}', 200);
      });
      expect(
        await BetaDiagnosticsClient(client, endpoint).send(report, code),
        isTrue,
      );
      expect(calls, 2);
    },
  );

  test(
    'untrusted destination and unconfirmed receiver are not success',
    () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        return http.Response('{"ok":false}', 200);
      });
      expect(
        await BetaDiagnosticsClient(
          client,
          Uri.parse('http://example.test'),
        ).send(report, code),
        isFalse,
      );
      expect(calls, 0);
      expect(
        await BetaDiagnosticsClient(client, endpoint).send(report, code),
        isFalse,
      );
      expect(calls, 1);
    },
  );

  testWidgets('sin servidor no aparecen controles de envío', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BetaDiagnosticsScreen()));
    expect(find.text('Programa beta'), findsOneWidget);
    expect(find.text('El envío no está habilitado en esta compilación.'),
        findsOneWidget);
    expect(find.text('Enviar diagnóstico'), findsNothing);
  });
}
