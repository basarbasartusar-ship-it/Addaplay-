// বিল্ডের সময় ঠিক করা হয়:
//   flutter build apk --dart-define=API_BASE=https://your-server.com --dart-define=PAY_NUMBER=01XXXXXXXXX
const String kApiBase = String.fromEnvironment('API_BASE', defaultValue: 'https://addaplay.onrender.com');
const String kPayNumber = String.fromEnvironment('PAY_NUMBER', defaultValue: '01XXXXXXXXX');
