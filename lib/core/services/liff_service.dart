import 'dart:developer';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Helper function to get liff from window object
@JS('liff')
external JSAny? get _liffGlobal;

/// LIFF Service for LINE Login integration
class LiffService {
  // Toggle mock LIFF helpers via --dart-define=DEV_MODE=true
  static const bool _isDevelopment = bool.fromEnvironment(
    'DEV_MODE',
    defaultValue: false,
  );
  static const String _liffId = String.fromEnvironment(
    'LIFF_ID',
    defaultValue: 'YOUR_LIFF_ID_HERE',
  );

  static bool _isInitialized = false;
  static LiffProfile? _profile;
  static LiffProfile? _mockProfile;

  /// userId ของ mock profile — ใช้ตรวจ session ค้างจาก build ที่เคยรันใน mock mode
  static const String mockUserId = 'LIFF_DEV_USER';

  static bool get _isMockMode =>
      _isDevelopment || _liffId.isEmpty || _liffId == 'YOUR_LIFF_ID_HERE';

  /// Returns true when LIFF runs in mocked/development mode.
  static bool get isMockMode => _isMockMode;

  static LiffProfile _ensureMockProfile() {
    _mockProfile ??= LiffProfile(
      userId: mockUserId,
      displayName: 'LIFF Development User',
      pictureUrl:
          'https://dummyimage.com/200x200/009688/ffffff.png&text=LINE+DEV',
      statusMessage: 'Mock profile (DEV_MODE)',
    );
    return _mockProfile!;
  }

  /// Initialize LIFF
  static Future<bool> init() async {
    if (_isInitialized) return true;

    if (_isMockMode) {
      _isInitialized = true;
      _profile ??= _ensureMockProfile();
      log(
        'LIFF initialized in mock mode (DEV_MODE=${_isDevelopment}, LIFF_ID="$_liffId")',
      );
      return true;
    }

    try {
      if (!kIsWeb) {
        log('LIFF is only available on web platform');
        return false;
      }

      // Check if liff is available
      if (!_isLiffAvailable()) {
        log('LIFF SDK is not loaded');
        return false;
      }

      // Initialize LIFF
      await _liffInit(_liffId);
      _isInitialized = true;
      log('LIFF initialized successfully');
      return true;
    } catch (e) {
      log('Error initializing LIFF: $e');
      return false;
    }
  }

  /// Check if user is logged in
  static bool isLoggedIn() {
    if (_isMockMode) return true;
    if (!_isInitialized || !kIsWeb) return false;
    return _liffIsLoggedIn();
  }

  /// True when running inside the LINE in-app browser (LIFF in-client).
  /// In this mode the user is already authenticated with LINE — calling
  /// login() is unnecessary and triggers the "เข้าสู่ระบบแล้ว แตะ ดำเนินการต่อ"
  /// dialog. Use this to skip login() and read the profile directly.
  static bool isInClient() {
    if (_isMockMode) return false;
    if (!_isInitialized || !kIsWeb) return false;
    return _liffIsInClient();
  }

  /// Login with LINE
  static Future<void> login() async {
    if (_isMockMode) {
      _isInitialized = true;
      _profile ??= _ensureMockProfile();
      return;
    }
    if (!_isInitialized) {
      await init();
    }
    _recordLoginAttempt();
    _liffLogin();
  }

  // จำนวนครั้งที่เรียก liff.login() ในแท็บนี้ — เก็บใน sessionStorage เพราะ
  // login() redirect ออกจากหน้าแล้วกลับมาใหม่ (state ใน Dart หายหมด)
  // ใช้กันวนลูป: iOS เด้ง "Open this page in LINE?" แล้วกลับมาโดยไม่ได้ login
  static const String _loginAttemptsKey = 'liff_login_attempts';
  static const Duration _loginAttemptWindow = Duration(minutes: 2);

  static List<int> _readLoginAttempts() {
    try {
      final raw = web.window.sessionStorage.getItem(_loginAttemptsKey);
      if (raw == null || raw.isEmpty) return [];
      final cutoff = DateTime.now()
          .subtract(_loginAttemptWindow)
          .millisecondsSinceEpoch;
      return raw
          .split(',')
          .map(int.tryParse)
          .whereType<int>()
          .where((t) => t >= cutoff)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static void _recordLoginAttempt() {
    if (!kIsWeb) return;
    try {
      final attempts = _readLoginAttempts()
        ..add(DateTime.now().millisecondsSinceEpoch);
      web.window.sessionStorage.setItem(_loginAttemptsKey, attempts.join(','));
    } catch (_) {}
  }

  /// จำนวนครั้งที่เรียก login() ภายใน 2 นาทีล่าสุดของแท็บนี้
  static int recentLoginAttempts() {
    if (_isMockMode || !kIsWeb) return 0;
    return _readLoginAttempts().length;
  }

  /// ล้างตัวนับเมื่อ login สำเร็จ
  static void clearLoginAttempts() {
    if (!kIsWeb) return;
    try {
      web.window.sessionStorage.removeItem(_loginAttemptsKey);
    } catch (_) {}
  }

  /// Logout from LINE.
  ///
  /// In the LINE in-app browser (in-client) we must NOT call liff.logout():
  /// the user stays authenticated with the LINE app, so logging out clears the
  /// LIFF session while login() can't recreate it (it only pops the
  /// "เข้าสู่ระบบแล้ว" dialog) — the splash page would then loop forever.
  /// We only drop the cached profile; the caller decides where to navigate.
  static void logout() {
    if (_isMockMode) {
      _profile = null;
      return;
    }
    if (!_isInitialized || !kIsWeb) return;
    if (_liffIsInClient()) {
      _profile = null;
      return;
    }
    _liffLogout();
    _profile = null;
  }

  /// Get user profile
  static Future<LiffProfile?> getProfile() async {
    if (_isMockMode) {
      _profile ??= _ensureMockProfile();
      return _profile;
    }

    if (_profile != null) return _profile;

    if (!_isInitialized) {
      final initialized = await init();
      if (!initialized) return null;
    }

    if (!isLoggedIn()) return null;

    try {
      final profileData = await _liffGetProfile();
      _profile = LiffProfile.fromJson(profileData);
      return _profile;
    } catch (e) {
      final errorMessage = e.toString();
      log('Error getting profile: $errorMessage');

      // Check if it's a permission/scope error
      if (errorMessage.contains('permission') ||
          errorMessage.contains('scope') ||
          errorMessage.contains('not in LIFF app scope')) {
        log('❌ LIFF scope error detected!');
        log(
          '⚠️  Please add "profile" scope to your LIFF app in LINE Developers Console',
        );
        log(
          '📝 Steps: LINE Developers Console → Your Channel → LIFF → Select your app → Add "profile" scope → Update',
        );
      }

      return null;
    }
  }

  /// Get access token
  static String? getAccessToken() {
    if (_isMockMode) return 'mock-access-token';
    if (!_isInitialized || !kIsWeb) return null;
    try {
      return _liffGetAccessToken();
    } catch (e) {
      log('Error getting access token: $e');
      return null;
    }
  }

  /// Close LIFF window.
  ///
  /// Note: liff.closeWindow() only takes effect inside the LINE in-app browser
  /// (in-client). It silently no-ops in an external browser. Returns true when
  /// the close was actually attempted.
  static bool closeWindow() {
    if (_isMockMode) return false;
    if (!_isInitialized || !kIsWeb) {
      log('closeWindow skipped: initialized=$_isInitialized, web=$kIsWeb');
      return false;
    }
    if (!_liffIsInClient()) {
      log(
        'closeWindow skipped: not in-client (closeWindow only works in LINE app)',
      );
      return false;
    }
    try {
      _liffCloseWindow();
      log('closeWindow: liff.closeWindow() called');
      return true;
    } catch (e) {
      log('closeWindow error: $e');
      return false;
    }
  }

  // JavaScript interop methods using dart:js_interop
  static bool _isLiffAvailable() {
    return _liff != null;
  }

  static _Liff? get _liff {
    try {
      final liffObj = _liffGlobal;
      return liffObj != null && !liffObj.isUndefined && !liffObj.isNull
          ? liffObj as _Liff
          : null;
    } catch (e) {
      log('Error getting liff property: $e');
      return null;
    }
  }

  static Future<void> _liffInit(String liffId) async {
    final liff = _liff;
    if (liff == null) return;

    final config = _LiffConfig(liffId: liffId.toJS);
    await liff.init(config).toDart;
  }

  static bool _liffIsLoggedIn() {
    final liff = _liff;
    return liff?.isLoggedIn().toDart ?? false;
  }

  static bool _liffIsInClient() {
    final liff = _liff;
    return liff?.isInClient().toDart ?? false;
  }

  static void _liffLogin() {
    final liff = _liff;
    liff?.login();
  }

  static void _liffLogout() {
    final liff = _liff;
    liff?.logout();
  }

  static Future<Map<String, dynamic>> _liffGetProfile() async {
    final liff = _liff;
    if (liff == null) return {};

    final profile = await liff.getProfile().toDart;
    return {
      'userId': profile.userId.toDart,
      'displayName': profile.displayName.toDart,
      'pictureUrl': profile.pictureUrl?.toDart,
      'statusMessage': profile.statusMessage?.toDart,
    };
  }

  static String? _liffGetAccessToken() {
    final liff = _liff;
    return liff?.getAccessToken()?.toDart;
  }

  static void _liffCloseWindow() {
    final liff = _liff;
    liff?.closeWindow();
  }
}

// JS Interop definitions for LIFF
@JS()
@anonymous
extension type _Liff._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> init(_LiffConfig config);
  external JSBoolean isLoggedIn();
  external JSBoolean isInClient();
  external void login();
  external void logout();
  external JSPromise<_LiffProfile> getProfile();
  external JSString? getAccessToken();
  external void closeWindow();
}

@JS()
@anonymous
extension type _LiffConfig._(JSObject _) implements JSObject {
  external factory _LiffConfig({JSString liffId});
}

@JS()
@anonymous
extension type _LiffProfile._(JSObject _) implements JSObject {
  external JSString get userId;
  external JSString get displayName;
  external JSString? get pictureUrl;
  external JSString? get statusMessage;
}

/// LINE User Profile Model
class LiffProfile {
  final String userId;
  final String displayName;
  final String? pictureUrl;
  final String? statusMessage;

  LiffProfile({
    required this.userId,
    required this.displayName,
    this.pictureUrl,
    this.statusMessage,
  });

  factory LiffProfile.fromJson(Map<String, dynamic> json) {
    return LiffProfile(
      userId: json['userId'] as String,
      displayName: json['displayName'] as String,
      pictureUrl: json['pictureUrl'] as String?,
      statusMessage: json['statusMessage'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'displayName': displayName,
      'pictureUrl': pictureUrl,
      'statusMessage': statusMessage,
    };
  }
}
