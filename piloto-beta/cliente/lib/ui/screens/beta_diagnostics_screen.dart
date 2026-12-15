import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:system_info2/system_info2.dart';

import '../../core/constants/app_config.dart';
import '../../core/services/beta_diagnostics_service.dart';

class BetaDiagnosticsScreen extends StatefulWidget {
  const BetaDiagnosticsScreen({super.key});
  @override
  State<BetaDiagnosticsScreen> createState() => _BetaDiagnosticsScreenState();
}

class _BetaDiagnosticsScreenState extends State<BetaDiagnosticsScreen> {
  static const _endpoint = String.fromEnvironment('DULCENAV_BETA_ENDPOINT');
  static const _version = String.fromEnvironment(
    'DULCENAV_DISPLAY_VERSION',
    defaultValue: AppConfig.appVersion,
  );
  static String _sessionInvite = '';
  final _invite = TextEditingController();
  BetaDiagnostic? _report;
  bool _sending = false;
  bool? _success;

  @override
  void initState() {
    super.initState();
    _invite.text = _sessionInvite;
    if (Platform.isWindows || Platform.isAndroid) {
      _report = BetaDiagnostic(
        appVersion: _version,
        os: Platform.operatingSystem,
        ramBucket: _memoryBucket(),
        screen: 'settings',
        eventType: 'settings_ok',
      );
    }
  }

  String _memoryBucket() {
    try {
      final bytes = SysInfo.getTotalPhysicalMemory();
      if (bytes <= 0) return 'unknown';
      final gb = bytes / (1024 * 1024 * 1024);
      if (gb < 4) return 'under4';
      if (gb < 8) return '4to7';
      if (gb < 16) return '8to15';
      return '16plus';
    } catch (_) {
      return 'unknown';
    }
  }

  @override
  void dispose() {
    _invite.dispose();
    super.dispose();
  }

  Future<void> _send(Uri endpoint, BetaDiagnostic report) async {
    final code = _invite.text.trim().toLowerCase();
    if (_sending ||
        _success == true ||
        !BetaDiagnosticsClient.validInvite(code))
      return;
    _sessionInvite = code;
    setState(() {
      _sending = true;
      _success = null;
    });
    final transport = http.Client();
    bool ok;
    try {
      ok = await BetaDiagnosticsClient(transport, endpoint).send(report, code);
    } finally {
      transport.close();
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _success = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final endpoint = Uri.tryParse(_endpoint);
    final report = _report;
    return Scaffold(
      appBar: AppBar(title: const Text('Programa beta')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'El envío es voluntario. No recopilamos actividad en segundo plano.',
          ),
          const SizedBox(height: 12),
          if (endpoint == null ||
              !BetaDiagnosticsClient.trustedEndpoint(endpoint) ||
              report == null)
            const Text('El envío no está habilitado en esta compilación.')
          else ...[
            const Text('Vista previa de lo que se enviará a Dulce Universe:'),
            Text('DulceNav: ${report.appVersion} · Sistema: ${report.os}'),
            Text('RAM aproximada (rango): ${report.ramBucket}'),
            const Text(
              'Pantalla: Ajustes · Resultado: abrió el programa beta.',
            ),
            const Text(
              'Se adjunta un ID aleatorio del reporte. No se incluyen URLs, '
              'historial, contraseñas, capturas ni texto escrito.',
            ),
            const SizedBox(height: 12),
            if (_sessionInvite.isEmpty || _success == false)
              TextField(
                controller: _invite,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'Código de invitación',
                ),
                onChanged: (_) => setState(() {}),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed:
                  _sending ||
                      _success == true ||
                      !BetaDiagnosticsClient.validInvite(
                        _invite.text.trim().toLowerCase(),
                      )
                  ? null
                  : () => _send(endpoint, report),
              child: Text(_sending ? 'Enviando…' : 'Enviar diagnóstico'),
            ),
            if (_success == true) const Text('Diagnóstico recibido.'),
            if (_success == false)
              const Text(
                'No se confirmó la recepción. '
                'Comprobá la conexión o el código y volvé a intentar.',
              ),
          ],
        ],
      ),
    );
  }
}
