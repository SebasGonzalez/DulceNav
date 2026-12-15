import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

class BetaDiagnostic {
  BetaDiagnostic({
    required this.appVersion,
    required this.os,
    required this.ramBucket,
    required this.screen,
    required this.eventType,
    String? eventId,
  }) : eventId = eventId ?? _newId();

  final String eventId, appVersion, os, ramBucket, screen, eventType;

  static String _newId() {
    final random = Random.secure();
    final b = List.generate(16, (_) => random.nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final hex = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Map<String, String> fields() => {
    'event_id': eventId,
    'app_version': appVersion,
    'os': os,
    'ram_bucket': ramBucket,
    'screen': screen,
    'event_type': eventType,
  };
}

class BetaDiagnosticsClient {
  BetaDiagnosticsClient(this._http, this.endpoint);
  final http.Client _http;
  final Uri endpoint;

  static bool trustedEndpoint(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host == 'script.google.com' &&
      uri.port == 443 &&
      uri.userInfo.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      RegExp(r'^/macros/s/[A-Za-z0-9_-]+/exec$').hasMatch(uri.path);

  static bool validInvite(String code) =>
      RegExp(r'^[0-9a-f]{32,64}$').hasMatch(code);

  Future<bool> send(BetaDiagnostic report, String invite) => _send(
    report,
    invite,
  ).timeout(const Duration(seconds: 12), onTimeout: () => false);

  Future<bool> _send(BetaDiagnostic report, String invite) async {
    if (!trustedEndpoint(endpoint) || !validInvite(invite)) return false;
    try {
      final request = http.Request('POST', endpoint)
        ..followRedirects = false
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode({...report.fields(), 'invite_code': invite});
      var response = await _http.send(request);
      if (response.statusCode == 302 || response.statusCode == 303) {
        final location = Uri.tryParse(response.headers['location'] ?? '');
        await _readSmall(response);
        if (location == null ||
            location.scheme != 'https' ||
            location.host != 'script.googleusercontent.com' ||
            location.port != 443 ||
            location.userInfo.isNotEmpty ||
            location.hasFragment ||
            location.path != '/macros/echo')
          return false;
        // Google ContentService serves its response from a different host.
        // Never forward the POST body or the invitation to that host.
        response = await _http.send(
          http.Request('GET', location)..followRedirects = false,
        );
      }
      if (response.statusCode != 200) return false;
      final body = jsonDecode(await _readSmall(response));
      return body is Map && body['ok'] == true;
    } catch (_) {
      return false; // Do not log request bodies, invite codes, or response URLs.
    }
  }

  static Future<String> _readSmall(http.StreamedResponse response) async {
    final bytes = <int>[];
    await for (final chunk in response.stream) {
      if (chunk.length > 4096 - bytes.length)
        throw const FormatException('Long response');
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes);
  }
}
