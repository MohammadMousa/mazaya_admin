import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'ui.dart';

const apiBase = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8085');

class ApiError implements Exception {
  ApiError(this.status, this.code, this.message);
  final int status;
  final String code;
  final String message;

  @override
  String toString() {
    final ar = _arabic[code];
    return isArabic && ar != null ? ar : message;
  }
}

const _arabic = {
  'WRONG_CREDENTIALS': 'اسم المستخدم أو كلمة المرور أو الرمز غير صحيح',
  'TOO_MANY_REQUESTS': 'محاولات كثيرة، حاول لاحقاً',
  'UNAUTHORIZED': 'انتهت الجلسة، سجّل الدخول من جديد',
  'PHONE_IN_USE': 'الرقم مسجل من قبل',
  'INVALID_PHONE': 'رقم الهاتف غير صحيح',
  'FIELD_REQUIRED': 'يوجد حقل مطلوب فارغ',
  'FIELD_TOO_LONG': 'النص أطول من المسموح',
  'ALREADY_DECIDED': 'تم البت في هذا الطلب من قبل',
  'ALREADY_PENDING': 'يوجد طلب مماثل بانتظار الموافقة',
  'REQUEST_OUTDATED': 'تغيّرت البيانات ولم يعد الطلب صالحاً',
  'FAMILY_FULL': 'وصلت العائلة للحد الأقصى',
  'WEAK_PASSWORD': 'كلمة المرور من 12 إلى 72 حرفاً',
  'DUPLICATE': 'موجود من قبل',
  'CANNOT_DISABLE_SELF': 'لا يمكنك إيقاف حسابك',
  'INVALID_DATES': 'التواريخ غير صحيحة',
  'INVALID_SETTING': 'قيمة إعداد غير صحيحة',
  'FILE_TOO_LARGE': 'حجم الملف أكبر من 5 ميجابايت',
  'BAD_FILE': 'تعذرت قراءة الملف',
};

class Api {
  static String? token;
  static String username = '';

  /// Called when the server no longer accepts the session.
  static void Function()? onSignedOut;

  static Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    username = p.getString('username') ?? '';
  }

  static Future<void> signedIn(String newToken, String name) async {
    token = newToken;
    username = name;
    final p = await SharedPreferences.getInstance();
    await p.setString('token', newToken);
    await p.setString('username', name);
  }

  static Future<void> clear() async {
    token = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    onSignedOut?.call();
  }

  static Map<String, String> get _auth => {if (token != null) 'Authorization': 'Bearer $token'};

  static Future<dynamic> get(String path) => _send('GET', path);
  static Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body);
  static Future<dynamic> put(String path, [Object? body]) => _send('PUT', path, body);

  static Future<dynamic> _send(String method, String path, [Object? body]) async {
    final req = http.Request(method, Uri.parse('$apiBase$path'))..headers.addAll(_auth);
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    return _read(await _guard(() async => http.Response.fromStream(await req.send())), path);
  }

  static Future<Uint8List> bytes(String path) async {
    final res = await _guard(() => http.get(Uri.parse('$apiBase$path'), headers: _auth));
    if (res.statusCode >= 300) await _read(res, path);
    return res.bodyBytes;
  }

  static Future<dynamic> upload(String path, String fileName, List<int> bytes) async {
    final req = http.MultipartRequest('POST', Uri.parse('$apiBase$path'))
      ..headers.addAll(_auth)
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    return _read(await _guard(() async => http.Response.fromStream(await req.send())), path);
  }

  static Future<http.Response> _guard(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(const Duration(seconds: 60));
    } catch (_) {
      throw ApiError(0, 'NETWORK', tr('تعذر الاتصال بالخادم', 'Cannot reach the server'));
    }
  }

  static Future<dynamic> _read(http.Response res, String path) async {
    final text = utf8.decode(res.bodyBytes);
    dynamic data;
    try {
      data = text.isEmpty ? null : jsonDecode(text);
    } catch (_) {}
    if (res.statusCode < 300) return data;
    final code = data is Map ? '${data['code'] ?? ''}' : '';
    if (res.statusCode == 401 && !path.endsWith('/auth/login')) await clear();
    throw ApiError(res.statusCode, code, data is Map ? '${data['message'] ?? res.statusCode}' : 'HTTP ${res.statusCode}');
  }
}
