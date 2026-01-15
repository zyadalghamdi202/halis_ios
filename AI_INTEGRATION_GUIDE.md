# AI Integration Guide for Lab Results

## Overview
This document explains how to set up and use the AI lab result explanation feature in the Halis app.

## Features
- **Lab Result Analysis**: Sends lab test results to AI provider for explanation
- **Multiple AI Providers**: Supports both OpenAI (GPT-3.5/GPT-4) and Google Gemini
- **User-Friendly UI**: Shows loading state and handles errors gracefully
- **Patient-Focused Explanations**: Generates simple, non-medical-advice explanations

## Setup Instructions

### 1. Choose an AI Provider

#### Option A: OpenAI (ChatGPT)
1. Sign up at https://platform.openai.com
2. Go to API Keys: https://platform.openai.com/account/api-keys
3. Create a new secret key
4. Copy your API key

#### Option B: Google Gemini (Recommended for free tier)
1. Sign up at https://ai.google.dev
2. Get API key at https://ai.google.dev/tutorials/setup
3. Copy your API key

### 2. Add API Keys

#### Method 1: Environment Variables (Recommended for Production)
Create a `.env` file in the project root:
```
OPENAI_API_KEY=your_key_here
GEMINI_API_KEY=your_key_here
```

Then load it in your app initialization (requires flutter_dotenv package).

#### Method 2: Direct Configuration (For Development Only)
Edit `lib/core/services/ai_config.dart`:
```dart
static const String openaiApiKey = 'sk-...your_actual_key...';
static const String geminiApiKey = 'your_gemini_key...';
```

### 3. Update AI Service

In `lib/core/services/ai_service.dart`, choose your provider:

```dart
// Use OpenAI (default)
final explanation = await AIService.getLabResultExplanation(
  testName: testName,
  testValue: testValue,
  referenceRange: referenceRange,
  unit: unit,
);

// OR use Gemini
final explanation = await AIService.getLabResultExplanationGemini(
  testName: testName,
  testValue: testValue,
  referenceRange: referenceRange,
  unit: unit,
);
```

## Usage Examples

### Home Screen - Lab Result Explanation
```dart
// In home_screen.dart
_showAIExplanation(
  testName: 'Creatinine',
  testValue: '0.9',
  referenceRange: '0.7-1.3',
);
```

### Lab Tests Screen - Full Lab Report
```dart
// In lab_tests_screen.dart
_showAIExplanationDialog(context);
```

## API Response Examples

### OpenAI Response
```json
{
  "choices": [
    {
      "message": {
        "content": "Your creatinine level is within the normal range, indicating your kidneys are functioning properly..."
      }
    }
  ]
}
```

### Gemini Response
```json
{
  "candidates": [
    {
      "content": {
        "parts": [
          {
            "text": "Your creatinine level is within the normal range..."
          }
        ]
      }
    }
  ]
}
```

## Error Handling

The app includes comprehensive error handling:

```dart
- Network errors: "Network error: ..."
- Authentication failures: "Authentication failed. Please check your API key."
- Rate limiting: "Rate limit exceeded. Please try again later."
- Timeout: Automatically retries after 30 seconds
- Invalid responses: Shows user-friendly error message
```

## Testing

### Test with Mock Data
Add test lab results to `home_screen.dart`:
```dart
final testResults = [
  LabResult(
    id: '1',
    testName: 'Creatinine',
    testValue: '0.9',
    unit: 'mg/dL',
    referenceRange: '0.7-1.3',
    status: 'Complete',
    scheduledDate: DateTime.now(),
    scheduledTime: '11:00 AM',
  ),
];
```

### Local Testing without API
Replace `AIService` calls with mock responses in development:
```dart
Future<String> _getMockExplanation(String testName) async {
  await Future.delayed(const Duration(seconds: 1));
  return 'This is a mock explanation for $testName testing.';
}
```

## Security Best Practices

1. **Never commit API keys** - Use environment variables
2. **Use .gitignore** - Add `.env` and `ai_config.dart` to `.gitignore`
3. **Rotate keys regularly** - Update API keys periodically
4. **Rate limiting** - Implement API usage limits to prevent abuse
5. **Input validation** - Validate lab values before sending to API

## Performance Optimization

1. **Caching** - Cache explanations to reduce API calls:
```dart
final explanationCache = <String, String>{};

if (explanationCache.containsKey(cacheKey)) {
  return explanationCache[cacheKey]!;
}
```

2. **Batch requests** - Group multiple lab results:
```dart
// Send multiple results at once instead of individual calls
final explanations = await Future.wait([
  getLabResultExplanation(...),
  getLabResultExplanation(...),
]);
```

3. **Implement request debouncing** - Prevent rapid consecutive requests

## Troubleshooting

### Issue: 401 Unauthorized
- ✅ Check API key is correct
- ✅ Verify API key is active (not revoked)
- ✅ Ensure API key has required permissions

### Issue: 429 Rate Limited
- ✅ Wait before retrying
- ✅ Implement exponential backoff
- ✅ Upgrade API plan for higher limits

### Issue: Timeout Errors
- ✅ Check internet connection
- ✅ Increase timeout duration in `ai_config.dart`
- ✅ Check API provider status

### Issue: No Response from API
- ✅ Verify API endpoint URL is correct
- ✅ Check request format matches API spec
- ✅ Review API response parsing logic

## Switching Between Providers

### From OpenAI to Gemini:
```dart
// Before
final explanation = await AIService.getLabResultExplanation(...);

// After
final explanation = await AIService.getLabResultExplanationGemini(...);
```

### Pros and Cons

**OpenAI (GPT-3.5/4):**
- ✅ Better explanation quality
- ✅ More natural language
- ❌ Paid service
- ❌ Requires API key

**Google Gemini:**
- ✅ Free tier available
- ✅ Competitive quality
- ✅ Easy setup
- ❌ Limited free tier requests

## File Structure
```
lib/
├── core/
│   ├── services/
│   │   ├── ai_service.dart          # Main AI integration
│   │   └── ai_config.dart           # Configuration & constants
│   └── models/
│       └── lab_result.dart          # Lab result data model
└── presentation/
    └── screens/
        ├── home/
        │   └── home_screen.dart     # Shows lab results with AI explanation
        └── lab/
            └── lab_tests_screen.dart # Detailed lab tests with AI explanations
```

## Next Steps

1. ✅ Set up your API key (OpenAI or Gemini)
2. ✅ Update `ai_config.dart` or use environment variables
3. ✅ Test the AI explanation button on the home screen
4. ✅ Monitor API usage and costs
5. ✅ Implement caching for frequently requested explanations
6. ✅ Add user feedback mechanism for explanation quality

## Support & Resources

- OpenAI Documentation: https://platform.openai.com/docs
- Google Gemini Documentation: https://ai.google.dev
- Flutter HTTP Package: https://pub.dev/packages/http
