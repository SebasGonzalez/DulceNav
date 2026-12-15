import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:system_info2/system_info2.dart';

import '../../core/constants/app_config.dart';
import '../../core/services/beta_automatic_diagnostics.dart';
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
  bool _savingConsent = false;
  String? _consentError;
  bool? _success;

  @override
  void initState() {
    super.initState();
    BetaAutomaticDiagnostics.instance.addListener(_onConsentChanged);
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
    BetaAutomaticDiagnostics.instance.removeListener(_onConsentChanged);
    _invite.dispose();
    super.dispose();
  }

  void _onConsentChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _setAutomatic(bool enabled) async {
    final automatic = BetaAutomaticDiagnostics.instance;
    final code = _invite.text.trim().toLowerCase();
    setState(() {
      _savingConsent = true;
      _consentError = null;
    });
    final ok = enabled
        ? await automatic.enablePersisted(code)
        : await automatic.disablePersisted();
    if (!enabled) _sessionInvite = '';
    if (!mounted) return;
    setState(() {
      _savingConsent = false;
      if (!enabled) _invite.clear();
      if (!ok) {
        _consentError = enabled
            ? 'No se pudo guardar el permiso de forma segura. El envío sigue apagado.'
            : 'El envío está apagado en esta sesión, pero no se pudo verificar el borrado. '
                'No reinicies sin volver a intentar o pedir que revoquen tu código.';
      }
    });
  }

  Future<void> _send(Uri endpoint, BetaDiagnostic report) async {
    final code = _invite.text.trim().toLowerCase();
    if (_sending ||
        _success == true ||
        !BetaDiagnosticsClient.validInvite(code)) return;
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
            'El envío es voluntario y los diagnósticos automáticos vienen apagados.',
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
            if (BetaAutomaticDiagnostics.available) ...[
              const Text(
                'Al unirte aceptás el envío automático de un aviso de arranque '
                'y de resultados de descargas futuras. No se envían enlaces, '
                'archivos, historial ni registros de errores completos. '
                'Podés salir del programa y dejar de enviar en cualquier momento.',
              ),
              if (BetaAutomaticDiagnostics.instance.enabled)
                SwitchListTile(
                  title: const Text('Diagnósticos automáticos activados'),
                  value: true,
                  onChanged: _savingConsent ? null : _setAutomatic,
                )
              else
                FilledButton.tonal(
                  onPressed: !_savingConsent &&
                          BetaDiagnosticsClient.validInvite(
                            _invite.text.trim().toLowerCase(),
                          )
                      ? () => _setAutomatic(true)
                      : null,
                  child: const Text('Aceptar y activar el Programa beta'),
                ),
              const SizedBox(height: 12),
            ],
            if (_consentError != null) Text(_consentError!),
            if (_consentError != null &&
                !BetaAutomaticDiagnostics.instance.enabled)
              TextButton(
                  onPressed: _savingConsent ? null : () => _setAutomatic(false),
                  child: const Text('Volver a borrar el permiso')),
            FilledButton(
              onPressed: _sending ||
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
