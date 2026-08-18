import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

/// Asks YOUR server for an embed token.
///
/// The app sends only an assessment ID. It never sends a learner ID: the server
/// decides who the learner is, from its own session. If the app could name the
/// learner, anyone could submit results as anyone else.
class TokenService {
  static Future<String> mint(String assessmentId) async {
    final uri = Uri.parse('${Config.tokenServer}/api/edpire/token');

    late final http.Response res;
    try {
      res = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'assessmentId': assessmentId}),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw TokenException(
        'Could not reach the token server at ${Config.tokenServer}.\n\n'
        'Is it running (npm start in server/)? On the Android emulator the host '
        'machine is 10.0.2.2, not localhost.\n\n$e',
      );
    }

    if (res.statusCode == 401) {
      throw TokenException(
        'The token server returned 401. Its resolveLearner returned null, which '
        'is how it rejects an unauthenticated request.',
      );
    }
    if (res.statusCode != 200) {
      throw TokenException(
        'Token server returned ${res.statusCode}: ${res.body}',
      );
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final token = body['token'];
    if (token is! String || token.isEmpty) {
      throw TokenException('Token server returned no token: ${res.body}');
    }
    return token;
  }
}

class TokenException implements Exception {
  final String message;
  const TokenException(this.message);
  @override
  String toString() => message;
}

/// One published assessment, as offered by your server's picker endpoint.
class AssessmentSummary {
  final String id;
  final String title;
  final int? exerciseCount;

  const AssessmentSummary({
    required this.id,
    required this.title,
    this.exerciseCount,
  });

  factory AssessmentSummary.fromJson(Map<String, dynamic> json) =>
      AssessmentSummary(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'Untitled',
        exerciseCount: json['exerciseCount'] as int?,
      );
}

/// Ask YOUR server which assessments the learner can play.
///
/// This is the pattern you want in your own product: show people titles and let
/// them pick. Nobody should ever read or type an Edpire UUID. The ID travels
/// invisibly, from this list into the token request.
///
/// Your server calls Edpire with the API key and returns only titles and IDs,
/// neither of which is secret.
Future<List<AssessmentSummary>> listAssessments() async {
  final uri = Uri.parse('${Config.tokenServer}/api/edpire/assessments');

  late final http.Response res;
  try {
    res = await http.get(uri).timeout(const Duration(seconds: 15));
  } catch (e) {
    throw TokenException(
      'Could not reach the token server at ${Config.tokenServer}.\n\n'
      'Is it running (npm start in server/)? On the Android emulator the host '
      'machine is 10.0.2.2, not localhost.\n\n$e',
    );
  }

  if (res.statusCode != 200) {
    throw TokenException(
      'Token server returned ${res.statusCode}: ${res.body}',
    );
  }

  final body = jsonDecode(res.body) as Map<String, dynamic>;
  final list = (body['assessments'] as List<dynamic>? ?? const []);
  return list
      .map((e) => AssessmentSummary.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}
