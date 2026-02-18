import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:intl/intl.dart';

/// Service for AI-powered meeting summarization using Gemini
class AiService {
  static const String _apiKey = "AIzaSyBhePFNccRKI0K5ZqC2zvRcUqzD-Zh7b0Q";

  /// Generate structured meeting summary from raw description
  /// Returns Map with 'keyPoints', 'decisions', 'actionItems' arrays and 'followUpAt' DateTime
  Future<Map<String, dynamic>> generateMeetingSummary({
    required String title,
    required String contactPerson,
    required DateTime meetingAt,
    required String descriptionRaw,
    String? participants,
  }) async {
    // If description is empty, return empty arrays immediately
    if (descriptionRaw.trim().isEmpty) {
      debugPrint('Empty description, skipping AI call');
      return {
        'keyPoints': <String>[],
        'decisions': <String>[],
        'actionItems': <String>[],
        'followUpAt': null,
      };
    }

    try {
      // if (_apiKey.trim().isEmpty) {
      //   throw Exception('Missing GEMINI_API_KEY env var');
      // }

      final model = GenerativeModel(
        model: 'models/gemini-2.0-flash',
        apiKey: _apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.2,
          maxOutputTokens: 1024,
        ),
      );

      final prompt = _buildPrompt(
        title: title,
        contactPerson: contactPerson,
        meetingAt: meetingAt,
        descriptionRaw: descriptionRaw,
        participants: participants,
      );

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      if (response.text == null || response.text!.isEmpty) {
        throw Exception('Empty AI response');
      }

      // ROBUST JSON PARSING (Apps Script style)
      String responseText = response.text!.trim();
      
      // Step 1: Remove ```json and ``` if present
      if (responseText.startsWith('```json')) {
        responseText = responseText.replaceFirst(RegExp(r'^```json\s*'), '');
      } else if (responseText.startsWith('```')) {
        responseText = responseText.replaceFirst(RegExp(r'^```\s*'), '');
      }
      if (responseText.endsWith('```')) {
        responseText = responseText.replaceFirst(RegExp(r'\s*```$'), '');
      }
      responseText = responseText.trim();
      
      // Step 2: Extract JSON object substring from first "{" to last "}"
      final firstBrace = responseText.indexOf('{');
      final lastBrace = responseText.lastIndexOf('}');
      
      if (firstBrace == -1 || lastBrace == -1 || firstBrace >= lastBrace) {
        throw Exception('AI response invalid. Retry.');
      }
      
      final jsonSubstring = responseText.substring(firstBrace, lastBrace + 1);
      
      // Step 3: Parse JSON
      final parsed = jsonDecode(jsonSubstring) as Map<String, dynamic>;

      // Step 4: Normalize fields (handle missing keys gracefully)
      final keyPointsRaw = parsed['key_points'];
      final decisionsRaw = parsed['decisions'];
      final actionItemsRaw = parsed['action_items'];
      final followUpDatetimeRaw = parsed['follow_up_datetime'];

      // Convert to arrays or default to empty
      final keyPoints = _asStringList(keyPointsRaw);
      final decisions = _asStringList(decisionsRaw);
      final actionItems = _asStringList(actionItemsRaw);

      // Parse follow_up_datetime (empty string => null)
      DateTime? followUpAt;
      if (followUpDatetimeRaw != null) {
        final dateStr = followUpDatetimeRaw.toString().trim();
        if (dateStr.isNotEmpty) {
          try {
            followUpAt = DateTime.parse(dateStr);
          } catch (e) {
            debugPrint('Failed to parse follow_up_datetime: $e');
            followUpAt = null;
          }
        }
      }

      return {
        'keyPoints': keyPoints,
        'decisions': decisions,
        'actionItems': actionItems,
        'followUpAt': followUpAt,
      };
    } catch (e) {
      debugPrint('AI service error: $e');
      // Re-throw to let UI handle (show snackbar, don't clear input)
      rethrow;
    }
  }

  String _buildPrompt({
    required String title,
    required String contactPerson,
    required DateTime meetingAt,
    required String descriptionRaw,
    String? participants,
  }) {
    final tz = _getTimezoneOffset(meetingAt);
    
    return '''You are an executive meeting note assistant.

Return ONLY valid JSON with these keys:
- key_points: array of strings
- decisions: array of strings
- action_items: array of strings
- follow_up_datetime: ISO 8601 string WITH timezone ($tz) or null

Rules:
- Keep bullets short and professional.
- If no decisions, return [].
- Action items format: "Owner - Task - Due (if any)".
- If follow-up date/time is not clearly mentioned, follow_up_datetime must be null.
- Do not add any commentary outside JSON.

Transcript:
$descriptionRaw''';
  }

  String _getTimezoneOffset(DateTime dt) {
    final offset = dt.timeZoneOffset;
    final hours = offset.inHours;
    final minutes = offset.inMinutes.remainder(60).abs();
    final sign = hours >= 0 ? '+' : '-';
    return '$sign${hours.abs().toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
  }

  List<String> _asStringList(dynamic value) {
    if (value == null) return <String>[];
    if (value is List) {
      return value
          .map((e) => e?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return <String>[];
  }
}
