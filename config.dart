// বিল্ডের সময় ঠিক করা হয়:
//   flutter build apk --dart-define=API_BASE=https://your-server.com --dart-define=PAY_NUMBER=01XXXXXXXXX
// এমুলেটরে টেস্টের জন্য ডিফল্ট 10.0.2.2 (আসল ফোনে কাজ করবে না)
const String kApiBase = String.fromEnvironment('API_BASE', defaultValue: 'http://10.0.2.2:5000');
const String kPayNumber = String.fromEnvironment('PAY_NUMBER', defaultValue: '01XXXXXXXXX');
