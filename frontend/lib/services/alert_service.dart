import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_service.dart';

/// Direct Crash & Error Reporter for Kanavu Illam.
/// Securely relays unhandled exceptions to Discord via the backend gateway.
class AlertService {
  // De-duplication cache: avoids spamming if an error fires repeatedly
  static final Set<String> _reportedErrors = <String>{};
  static DateTime _lastReportTime = DateTime.fromMillisecondsSinceEpoch(0);

  /// Report an unhandled Flutter error (e.g. FlutterError.onError)
  static void reportFlutterError(FlutterErrorDetails details) {
    reportCrash(
      details.exception,
      details.stack,
      context: details.context?.toDescription(),
      library: details.library,
    );
  }

  /// Report any Dart unhandled exception (e.g. PlatformDispatcher.onError)
  static void reportCrash(
    Object error,
    StackTrace? stack, {
    String? context,
    String? library,
  }) {
    final now = DateTime.now();
    final errorString = error.toString();
    final dedupKey = '${error.runtimeType}:$errorString';

    // Prevent duplicate error spam within 30 seconds
    if (_reportedErrors.contains(dedupKey) &&
        now.difference(_lastReportTime).inSeconds < 30) {
      return;
    }

    _reportedErrors.add(dedupKey);
    _lastReportTime = now;

    // Clean up cache periodically
    if (_reportedErrors.length > 50) {
      _reportedErrors.clear();
    }

    // Format stack trace to the top 8 most relevant lines
    String formattedStack = 'No stack trace available';
    if (stack != null) {
      final lines = stack.toString().split('\n').take(8).toList();
      formattedStack = lines.join('\n');
    }

    // Fire-and-forget async POST to Discord
    _dispatchToDiscord(
      title: '🚨 Flutter App Crash / Exception',
      description: errorString.length > 1000
          ? '${errorString.substring(0, 1000)}...'
          : errorString,
      fields: [
        if (context != null && context.isNotEmpty)
          {'name': 'Context', 'value': context, 'inline': true},
        if (library != null && library.isNotEmpty)
          {'name': 'Library', 'value': library, 'inline': true},
        {
          'name': 'Platform',
          'value': defaultTargetPlatform.name,
          'inline': true,
        },
        {
          'name': 'Build Mode',
          'value': kReleaseMode
              ? 'Release'
              : (kProfileMode ? 'Profile' : 'Debug'),
          'inline': true,
        },
        {
          'name': 'Stack Trace',
          'value': '```dart\n${formattedStack.length > 900 ? '${formattedStack.substring(0, 900)}...' : formattedStack}\n```',
          'inline': false,
        },
      ],
    );
  }

  static void _dispatchToDiscord({
    required String title,
    required String description,
    required List<Map<String, dynamic>> fields,
  }) {
    try {
      final uri = Uri.parse('${ApiService.baseUrl}/alerts/crash');
      final payload = jsonEncode({
        'title': title,
        'description': description,
        'fields': fields,
      });

      http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: payload,
          )
          .catchError((_) {
            // Silently ignore network failures to ensure app stability
            return http.Response('', 500);
          });
    } catch (_) {
      // Never let monitoring code crash the application
    }
  }
}
