# Environment Setup Instructions

## Storing API Keys Securely

### For Development

1. Create a `.env` file in the project root (never commit this):
```
OPENAI_API_KEY=sk-your_actual_key_here
GEMINI_API_KEY=your_gemini_key_here
```

2. Add to `.gitignore`:
```
.env
.env.local
ai_config.dart
```

3. Install flutter_dotenv package:
```bash
flutter pub add flutter_dotenv
```

4. Update `pubspec.yaml` assets:
```yaml
flutter:
  assets:
    - .env
```

5. Load in `main.dart`:
```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  await dotenv.load();
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}
```

6. Use in ai_service.dart:
```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

final apiKey = dotenv.env['OPENAI_API_KEY'] ?? '';
```

### For Production (Firebase Remote Config)

1. Set up Firebase Remote Config
2. Add API keys as parameters
3. Fetch in app:
```dart
final remoteConfig = FirebaseRemoteConfig.instance;
await remoteConfig.fetchAndActivate();
final apiKey = remoteConfig.getString('openai_api_key');
```

### For Production (AWS Secrets Manager)

```dart
// Fetch from AWS Secrets Manager
final secretsManager = SecretsManager();
final secret = await secretsManager.getSecretValue(
  secretId: 'halis/openai-api-key'
);
final apiKey = jsonDecode(secret.secretString)['api_key'];
```

## Testing Without Real API Keys

Create a mock implementation for development:

```dart
// lib/core/services/ai_service_mock.dart
class AIServiceMock {
  static Future<String> getLabResultExplanation({
    required String testName,
    required String testValue,
    required String referenceRange,
    required String unit,
  }) async {
    await Future.delayed(const Duration(seconds: 1));
    return 'Mock explanation: Your $testName level of $testValue $unit is within the normal range of $referenceRange.';
  }
}
```

## Enabling the Feature

In `ai_service.dart`, add a feature flag:

```dart
const bool useRealAI = true; // Set to false for testing

static Future<String> getLabResultExplanation({
  required String testName,
  required String testValue,
  required String referenceRange,
  required String unit,
}) async {
  if (!useRealAI) {
    return AIServiceMock.getLabResultExplanation(...);
  }
  // ... real API call
}
```

## Cost Estimation

### OpenAI Pricing (as of 2024)
- GPT-3.5-turbo: $0.0005 per 1K input tokens + $0.0015 per 1K output tokens
- Average lab explanation: ~100 tokens input + 150 tokens output = ~$0.0003 per request
- Estimated cost for 10,000 requests/month: ~$3

### Google Gemini Pricing
- Free tier: 60 requests per minute
- Paid: $0.00075 per 1K input tokens + $0.003 per 1K output tokens
- Similar to OpenAI pricing at scale

## Rate Limiting & Quotas

Implement rate limiting to control costs:

```dart
class AIRateLimiter {
  static final Map<String, List<DateTime>> _requestTimes = {};
  static const int maxRequestsPerMinute = 10;

  static Future<bool> canMakeRequest(String userId) async {
    final now = DateTime.now();
    final minuteAgo = now.subtract(const Duration(minutes: 1));
    
    _requestTimes[userId] ??= [];
    _requestTimes[userId]!.removeWhere((t) => t.isBefore(minuteAgo));
    
    if (_requestTimes[userId]!.length >= maxRequestsPerMinute) {
      return false;
    }
    
    _requestTimes[userId]!.add(now);
    return true;
  }
}

// Usage
if (await AIRateLimiter.canMakeRequest(userId)) {
  final explanation = await AIService.getLabResultExplanation(...);
} else {
  showSnackBar('Too many requests. Please try again later.');
}
```

## Monitoring & Analytics

Track API usage:

```dart
class APIUsageTracker {
  static void logRequest(String provider, String endpoint, Duration duration) {
    debugPrint('API Request: $provider/$endpoint - ${duration.inMilliseconds}ms');
    // Send to analytics
    FirebaseAnalytics.instance.logEvent(
      name: 'ai_api_request',
      parameters: {
        'provider': provider,
        'endpoint': endpoint,
        'duration_ms': duration.inMilliseconds,
      },
    );
  }
  
  static void logError(String provider, String error) {
    debugPrint('API Error: $provider - $error');
    FirebaseCrashlytics.instance.recordError(error, StackTrace.current);
  }
}
```

## Security Checklist

- [ ] Never store API keys in version control
- [ ] Use environment variables or secret management
- [ ] Implement request signing/validation
- [ ] Add rate limiting to prevent abuse
- [ ] Monitor API usage for anomalies
- [ ] Rotate API keys regularly (every 90 days)
- [ ] Use HTTPS for all API calls
- [ ] Validate API responses before using
- [ ] Implement proper error handling
- [ ] Log suspicious activity
