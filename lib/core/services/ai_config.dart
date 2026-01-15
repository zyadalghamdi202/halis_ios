// lib/core/services/ai_config.dart
/// AI Service Configuration
/// 
/// This file contains configuration options for connecting to OpenAI.
/// Update these settings based on your needs.

class AIConfig {
  // OpenAI Configuration
  static const String openaiBaseUrl = 'https://api.openai.com/v1';
  static const String openaiModel = 'gpt-3.5-turbo'; // or gpt-4 for better results
  static const String openaiApiKey = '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'; // Replace with your API key or use environment variables
  
  // API Request Configuration
  static const int requestTimeoutSeconds = 30;
  static const double temperature = 0.7; // Lower = more deterministic, Higher = more creative
  static const int maxTokens = 200; // Max response length
  
  // Fallback responses for development/testing
  static const String fallbackExplanation = 
    'This test result is within normal ranges. Your health metrics appear to be good. '
    'Please consult with your healthcare provider for personalized medical advice.';
}