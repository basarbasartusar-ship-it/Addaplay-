import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as sio;
import '../config.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = '$kApiBase/api';

  /// লগইন করা ইউজারের তথ্য (কয়েন, ডায়মন্ড ইত্যাদি); UI এটা শুনে নিজে আপডেট হয়
  static final ValueNotifier<Map<String, dynamic>?> user = ValueNotifier<Map<String, dynamic>?>(null);

  /// কোনো লোকাল গেমে জেতা হয়েছে কি না (শুধু UI-র জন্য, সার্ভার এটা বিশ্বাস করে না)
  static final ValueNotifier<bool> hasWon = ValueNotifier<bool>(false);
  static void reportLocalWin() => hasWon.value = true;

  static String? _token;

  static Future<String?> getToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    return _token;
  }

  static Future<void> _saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  static Future<void> clearSession() async {
    _token = null;
    user.value = null;
    hasWon.value = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  static Future<http.Response> _call(String method, Uri uri, Map<String, String> headers, String? body) async {
    try {
      final Future<http.Response> f;
      if (method == 'GET') {
        f = http.get(uri, headers: headers);
      } else if (method == 'PUT') {
        f = http.put(uri, headers: headers, body: body);
      } else {
        f = http.post(uri, headers: headers, body: body);
      }
      return await f.timeout(const Duration(seconds: 20));
    } catch (_) {
      throw ApiException('সার্ভারে কানেক্ট করা যাচ্ছে না। ইন্টারনেট চেক করুন।');
    }
  }

  static Future<dynamic> _send(String method, String path, {Map<String, dynamic>? body, bool auth = true}) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final t = await getToken();
      if (t != null) headers['Authorization'] = 'Bearer $t';
    }
    final res = await _call(method, Uri.parse('$baseUrl$path'), headers, body == null ? null : jsonEncode(body));

    dynamic data;
    try {
      data = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body);
    } catch (_) {
      data = <String, dynamic>{};
    }
    final serverMsg = (data is Map && data['message'] is String) ? data['message'] as String : null;

    if (res.statusCode == 401 && auth) {
      await clearSession();
      throw ApiException(serverMsg ?? 'সেশন শেষ, আবার লগইন করুন', 401);
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(serverMsg ?? 'ত্রুটি (${res.statusCode})', res.statusCode);
    }
    return data;
  }

  static Map<String, dynamic> _normalizeUser(dynamic raw) {
    final m = Map<String, dynamic>.from(raw as Map);
    m['id'] = m['id'] ?? m['_id'];
    return m;
  }

  // ---------- অথ ----------
  static Future<void> login(String phone, String password) async {
    final data = await _send('POST', '/auth/login', body: {'phone': phone, 'password': password}, auth: false);
    await _saveToken(data['token'] as String);
    user.value = _normalizeUser(data['user']);
  }

  static Future<void> register(String name, String phone, String password, String gender) async {
    final data = await _send('POST', '/auth/register',
        body: {'name': name, 'phone': phone, 'password': password, 'gender': gender}, auth: false);
    await _saveToken(data['token'] as String);
    user.value = _normalizeUser(data['user']);
  }

  static Future<void> refreshMe() async {
    final data = await _send('GET', '/auth/me');
    user.value = _normalizeUser(data);
  }

  static Future<void> logout() async {
    try {
      await _send('POST', '/auth/logout');
    } catch (_) {}
    await clearSession();
  }

  static Future<List<dynamic>> explore() async {
    final data = await _send('GET', '/auth/explore');
    return data as List<dynamic>;
  }

  // ---------- ওয়ালেট ----------
  static Future<String> claimFirstWinGift() async {
    final data = await _send('POST', '/wallet/claim-first-win');
    await refreshMe();
    return (data['message'] as String?) ?? 'গিফট পেয়েছেন!';
  }

  static Future<String> rechargeRequest(String packageId, String method, String trxId) async {
    final data = await _send('POST', '/wallet/recharge-request',
        body: {'packageId': packageId, 'paymentMethod': method, 'paymentRefId': trxId});
    return (data['message'] as String?) ?? 'রিকোয়েস্ট পাঠানো হয়েছে';
  }

  // ---------- ভয়েস রুম ----------
  static Future<List<dynamic>> voiceRooms() async {
    final data = await _send('GET', '/rooms/voice');
    return data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> createVoiceRoom(String title, {String? password}) async {
    final data = await _send('POST', '/rooms/voice/create', body: {
      'title': title,
      if (password != null && password.isNotEmpty) 'password': password,
    });
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<Map<String, dynamic>> joinVoiceRoom(String id, {String? password}) async {
    final data = await _send('POST', '/rooms/voice/$id/join', body: {'password': password ?? ''});
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<void> leaveVoiceRoom(String id) async {
    try {
      await _send('POST', '/rooms/voice/$id/leave');
    } catch (_) {}
  }

  static Future<void> closeVoiceRoom(String id) => _send('POST', '/rooms/voice/$id/close');

  static Future<void> takeSeat(String id, int index) => _send('POST', '/rooms/voice/$id/seat', body: {'index': index});

  static Future<String> sendGift(String roomId, String giftId) async {
    final data = await _send('POST', '/rooms/voice/$roomId/gift', body: {'giftId': giftId});
    await refreshMe();
    return (data['message'] as String?) ?? 'গিফট পাঠানো হয়েছে';
  }

  // ---------- সকেট ----------
  static Future<sio.Socket> connectSocket() async {
    final t = await getToken();
    final socket = sio.io(
      kApiBase,
      sio.OptionBuilder().setTransports(['websocket']).setAuth({'token': t}).disableAutoConnect().build(),
    );
    socket.connect();
    return socket;
  }
}
