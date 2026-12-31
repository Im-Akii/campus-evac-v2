import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:campus_evac_shared/campus_evac_shared.dart';

import 'generated/protocol.dart';

/// Tells an n8n workflow about every escape, which posts it on Discord. See
/// `n8n/README.md`.
///
/// A game never waits for this. When a message does not arrive, it is lost and
/// the server log says why.
class EscapeResults {
  EscapeResults(
    this.address,
    this._key, {
    required this.onProblem,
    this.patience = const Duration(seconds: 10),
  });

  /// The names of the two values on the server that switch this on. In capitals,
  /// because Windows turns them into capitals anyway.
  static const addressName = 'RESULTS_ADDRESS';
  static const keyName = 'RESULTS_KEY';

  /// The header that shows n8n the message comes from this server.
  static const keyHeader = 'X-Results-Key';

  /// Reads both values with [read]. Null when they are not there, as on a
  /// laptop, or cannot be used. Then nothing is sent.
  static EscapeResults? configured(
    String? Function(String name) read, {
    required void Function(String problem) onProblem,
  }) {
    // A value that was set from a file can end with a line break.
    final address = read(addressName)?.trim() ?? '';
    final key = read(keyName)?.trim() ?? '';
    if (address.isEmpty && key.isEmpty) return null;
    final uri = Uri.tryParse(address);
    if (key.isEmpty || uri == null || !_isSafe(uri)) {
      onProblem(
        'Escapes are not sent: $addressName has to be an https address, and '
        '$keyName has to be set.',
      );
      return null;
    }
    return EscapeResults(uri, key, onProblem: onProblem);
  }

  /// The key must not travel in the open, except inside one computer.
  static bool _isSafe(Uri uri) => switch (uri.scheme) {
    'https' => uri.host.isNotEmpty,
    'http' => const {'localhost', '127.0.0.1'}.contains(uri.host),
    _ => false,
  };

  final Uri address;
  final String _key;

  /// How long n8n gets to answer.
  final Duration patience;

  /// Hears what went wrong, without the address or the key.
  final void Function(String problem) onProblem;

  /// What n8n gets. Nothing in it says who played.
  static Map<String, Object> messageFor(Level level, GameResult result) => {
    'level': level.index + 1,
    'levelName': level.label,
    'seconds': result.secondsUsed,
    'score': result.score,
    'grade': result.grade,
    'wrongChoices': result.wrongChoices,
  };

  /// Sends one escape. This never throws.
  Future<void> send(Level level, GameResult result) async {
    final client = HttpClient();
    try {
      final status = await _post(
        client,
        messageFor(level, result),
      ).timeout(patience);
      if (status < 200 || status > 299) {
        onProblem('n8n did not take an escape: it answered $status.');
      }
    } catch (error) {
      // Only the kind of error, because its text can contain the address.
      onProblem('n8n did not get an escape: ${error.runtimeType}.');
    } finally {
      client.close(force: true);
    }
  }

  Future<int> _post(HttpClient client, Map<String, Object> message) async {
    final request = await client.postUrl(address);
    request.headers
      ..contentType = ContentType.json
      ..set(keyHeader, _key);
    request.write(jsonEncode(message));
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  }
}
