// lib/core/services/ai_service.dart
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'ai_config.dart';

class AIService {
  static const int _maxRetries = 3;
  static const Duration _initialDelay = Duration(seconds: 1);

  /// Get AI-powered explanation for lab results using OpenAI
  static Future<String> getLabResultExplanation({
    required String testName,
    required String testValue,
    required String referenceRange,
    required String unit,
  }) async {
    int attempt = 0;
    Duration delay = _initialDelay;

    while (attempt < _maxRetries) {
      try {
        final url = '${AIConfig.openaiBaseUrl}/chat/completions';
        
        final response = await http.post(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${AIConfig.openaiApiKey}',
          },
          body: jsonEncode({
            'model': AIConfig.openaiModel,
            'messages': [{
              'role': 'user',
              'content': _buildPrompt(testName, testValue, referenceRange, unit),
            }],
            'temperature': AIConfig.temperature,
            'max_tokens': AIConfig.maxTokens,
          }),
        ).timeout(Duration(seconds: AIConfig.requestTimeoutSeconds));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data.containsKey('error')) {
            throw Exception('API Error: ${data['error']['message']}');
          }
          if (data.containsKey('choices') && data['choices'].isNotEmpty) {
            return data['choices'][0]['message']['content'].toString().trim();
          }
          throw Exception('No content in response');
        } else if (response.statusCode == 429) {
          // Rate limited - wait and retry
          attempt++;
          if (attempt < _maxRetries) {
            await Future.delayed(delay);
            delay = Duration(seconds: delay.inSeconds * 2); // Exponential backoff
            continue;
          }
          throw Exception('API rate limited (429). Too many requests. Please try again later.');
        } else if (response.statusCode == 401) {
          throw Exception('Authentication failed. Check your API key.');
        } else if (response.statusCode == 400) {
          final error = jsonDecode(response.body);
          throw Exception('Invalid request: ${error['error']['message']}');
        } else {
          throw Exception('Failed with status ${response.statusCode}: ${response.body}');
        }
      } catch (e) {
        if (e.toString().contains('429') || attempt >= _maxRetries) {
          throw Exception('Error: $e');
        }
        attempt++;
        await Future.delayed(delay);
        delay = Duration(seconds: delay.inSeconds * 2);
      }
    }
    throw Exception('Max retries exceeded');
  }

  static String _buildPrompt(String testName, String testValue, String referenceRange, String unit) {
    return 'Lab: $testName, Value: $testValue $unit, Range: $referenceRange\n\nYou are interpreting lab results for patients to understand their health parameters. give insights no more than five sentences. Make the text with no effects, no star symbols and no emojis.';
  }
}