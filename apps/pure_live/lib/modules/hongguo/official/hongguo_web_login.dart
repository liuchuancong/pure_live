// Dart port of hongguoTV's WebLogin (kotlin-tv/core); GPL-3.0-only.
// One official-website login session: the QR code the phone app scans, the
// poll that waits for the confirmation, and the redirect chain that settles
// the session cookie — its CSRF cookies surviving across the three steps.
// A dedicated dart:io client: redirects are followed by hand so every
// Set-Cookie on the chain is kept.
import 'dart:async' show TimeoutException;
import 'dart:convert' show base64Decode, jsonDecode, utf8;
import 'dart:io' show Cookie, HttpClient, HttpClientRequest, HttpClientResponse, HttpHeaders;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:pure_live/l10n/translations.dart';

const String _kBase = 'https://hongguoduanju.com';
const String _kLoginUa =
    'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/141.0.0.0 Safari/537.36';

/// The connect-phase bound, the same word the three transfer bounds below
/// carry: one ask in this file may take one bounded window, not the OS's own
/// SYN-retry schedule.
const Duration _kConnectTimeout = Duration(seconds: 15);

final class _LoginCookie {
  const _LoginCookie(this.name, this.value, this.expiresAt);

  final String name;
  final String value;
  final int expiresAt;

  bool get alive => expiresAt <= 0 || expiresAt * 1000 > DateTime.now().millisecondsSinceEpoch;
}

/// RFC 6265 §5.3: when a Set-Cookie carries both attributes, Max-Age wins and
/// Expires is ignored — reading Expires alone would let a server-killed
/// cookie (Max-Age=0 beside an old future date) stay alive for the whole
/// sign-in (the official client's same rule). No attribute at all is a
/// session cookie: 0, which [_LoginCookie.alive] reads as always living.
int _loginCookieExpiresAt(Cookie cookie) {
  final maxAge = cookie.maxAge;
  if (maxAge != null) return DateTime.now().millisecondsSinceEpoch ~/ 1000 + maxAge;
  return (cookie.expires?.millisecondsSinceEpoch ?? 0) ~/ 1000;
}

/// The QR code to show, and how long it stays valid.
final class HongguoQrCode {
  /// Creates the code.
  const HongguoQrCode({required this.image, required this.expiresIn});

  /// The code's PNG bytes.
  final Uint8List image;

  /// Seconds until the code expires.
  final int expiresIn;
}

/// One website login session; one instance per QR code shown.
final class HongguoWebLogin {
  /// Creates the session; the [proxy] field (`host:port`) routes the
  /// browser-flow requests through the app's proxy when one is in force,
  /// and `_clientFactory` replaces the session's own transport in tests.
  HongguoWebLogin({this.proxy, @visibleForTesting this._clientFactory});

  /// The proxy endpoint in force, or null for direct.
  final String? proxy;
  final HttpClient Function()? _clientFactory;
  final List<_LoginCookie> _cookies = [];
  String _token = '';
  HttpClient? _io;
  String _mobile = '';
  bool _codeSent = false;

  /// Releases the session's transport.
  void dispose() {
    _io?.close(force: true);
    _io = null;
  }

  HttpClient _client() => _io ??= _newClient();

  HttpClient _newClient() {
    final made = _clientFactory?.call();
    if (made != null) return made;
    // The connect phase (DNS, TCP, TLS — through the app proxy when one is
    // set) completes inside `openUrl`, ahead of the three bounded verbs this
    // file wraps; an unbounded connect would stall the QR poll loop on a dead
    // proxy host for as long as the OS keeps retrying SYN.
    final client = HttpClient()..connectionTimeout = _kConnectTimeout;
    final proxy = this.proxy;
    if (proxy != null && proxy.contains(':')) {
      client.findProxy = (uri) => 'PROXY $proxy';
    }
    return client;
  }

  /// Sends the login call. The request rides along in the answer so a
  /// caller whose body read times out can abort the transfer — an aborted
  /// socket dies at once instead of hanging on the server's own schedule.
  Future<(HttpClientRequest, HttpClientResponse)> _send(Uri url, {Map<String, String>? form}) async {
    {
      // openUrl is the one dart:io verb whose failure is a bare SocketException
      // (DNS, refusal, handshake) — the same transport class the two timeouts
      // below wrap, so it wears the module's own word instead of the engine's.
      final HttpClientRequest request;
      try {
        request = await _client().openUrl(form == null ? 'GET' : 'POST', url);
      } on Object {
        throw HongguoLoginFailure(t.hongguo.loginNetworkFailed);
      }
      request
        ..followRedirects = false
        ..persistentConnection = false
        ..headers.set('User-Agent', _kLoginUa)
        ..headers.set('Referer', '$_kBase/')
        ..headers.set('Origin', _kBase)
        ..headers.set('Accept', 'application/json, text/javascript');
      final csrf = _cookie('passport_csrf_token');
      if (csrf != null) {
        request.headers.set('x-tt-passport-csrf-token', csrf.value);
      }
      final jar = _cookies.where((cookie) => cookie.alive).map((cookie) => '${cookie.name}=${cookie.value}').join('; ');
      if (jar.isNotEmpty) {
        request.headers.set('Cookie', jar);
      }
      if (form != null) {
        final body = form.entries.map((entry) => '${entry.key}=${Uri.encodeQueryComponent(entry.value)}').join('&');
        final bytes = utf8.encode(body);
        request.headers.set('Content-Type', 'application/x-www-form-urlencoded');
        request.headers.contentLength = bytes.length;
        request.add(bytes);
      }
      final HttpClientResponse response;
      try {
        response = await request.close().timeout(const Duration(seconds: 15));
      } on TimeoutException {
        // The timed-out ask must not keep its socket: abort tears the
        // transfer down at once instead of leaving a half-open connection
        // for the server or the platform to collect.
        request.abort();
        throw HongguoLoginFailure(t.hongguo.loginConnectTimeout);
      }
      _absorb(response.cookies.map((cookie) => _LoginCookie(cookie.name, cookie.value, _loginCookieExpiresAt(cookie))));
      return (request, response);
    }
  }

  void _absorb(Iterable<_LoginCookie> fresh) {
    for (final cookie in fresh) {
      _cookies.removeWhere((kept) => kept.name == cookie.name);
      if (cookie.value.isNotEmpty) _cookies.add(cookie);
    }
  }

  _LoginCookie? _cookie(String name) {
    for (final cookie in _cookies) {
      if (cookie.name == name && cookie.alive) return cookie;
    }
    return null;
  }

  Future<Map<String, Object?>> _call(
    String path, {
    Map<String, String>? data,
    Map<String, String> params = const {},
  }) async {
    final query = {
      'aid': '513755',
      'passport_jssdk_version': '3.4.10',
      'passport_jssdk_type': 'normal',
      'account_sdk_source': 'web',
      'is_from_ttaccountsdk': '1',
      'language': 'zh',
      ...params,
    };
    final uri = Uri.https('hongguoduanju.com', path, query);
    final (request, response) = await _send(uri, form: data);
    final String text;
    try {
      text = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      // Same rule as the connect timeout: the stalled read's socket goes
      // down with the ask, not on the server's schedule.
      request.abort();
      throw HongguoLoginFailure(t.hongguo.loginResponseTimeout);
    } on Object {
      // A body that dies mid-transfer (the server's RST, a closed
      // connection) throws the engine's SocketException — the same transport
      // class openUrl's wrap above names, so it wears the module's word too
      // instead of printing raw on the login sheet.
      request.abort();
      throw HongguoLoginFailure(t.hongguo.loginNetworkFailed);
    }
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on Object {
      throw HongguoLoginFailure(t.hongguo.loginFormatBad);
    }
    if (decoded is! Map<String, Object?>) {
      throw HongguoLoginFailure(t.hongguo.loginFormatBad);
    }
    return decoded;
  }

  Map<String, Object?> _checked(Map<String, Object?> reply) {
    final data = reply['data'];
    if (data is! Map<String, Object?>) {
      throw HongguoLoginFailure(t.hongguo.loginFormatBad);
    }
    if (reply['message'] != 'success') {
      final code = data['error_code'] is num ? (data['error_code']! as num).toInt() : -1;
      final described = data['description'];
      final message = described is String && described.isNotEmpty ? described : t.hongguo.loginFailedGeneric;
      throw HongguoLoginFailure(t.hongguo.loginFailedWithCode(message: message, code: code));
    }
    return data;
  }

  /// Fetches a fresh QR code to show.
  Future<HongguoQrCode> qr() async {
    final data = _checked(await _call('/passport/web/get_qrcode/', params: {'next': '$_kBase/'}));
    final token = data['token'];
    final encoded = data['qrcode'];
    if (token is! String || token.isEmpty || encoded is! String || !encoded.contains('base64,')) {
      throw HongguoLoginFailure(t.hongguo.qrDataMalformed);
    }
    _token = token;
    final raw = encoded.substring(encoded.indexOf('base64,') + 7);
    final expiry = data['expire_time'] is num ? (data['expire_time']! as num).toInt() : 180;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final seconds = expiry > 1000000000 ? (expiry - now).clamp(0, 600) : expiry.clamp(0, 600);
    // The picture's bytes are untrusted payload: a malformed base64 must
    // leave as the QR's own word, not a raw FormatException the login pane
    // would print verbatim.
    try {
      return HongguoQrCode(image: base64Decode(raw), expiresIn: seconds);
    } on FormatException {
      throw HongguoLoginFailure(t.hongguo.qrDataMalformed);
    }
  }

  /// Whether the visitor confirmed the code yet; false while waiting.
  Future<bool> poll() async {
    if (_token.isEmpty) {
      throw HongguoLoginFailure(t.hongguo.qrNotReady);
    }
    final data = _checked(await _call('/passport/web/check_qrconnect/', params: {'next': '$_kBase/', 'token': _token}));
    // The passport answers the status as a number when it feels like it;
    // both shapes must hit the same branch or an expired QR never expires
    // and a confirmed one never finishes its redirect.
    final status = '${data['status']}';
    if (status == '5' || status == 'expired') {
      throw HongguoLoginFailure(t.hongguo.qrExpired);
    }
    if (status == '3' || status == 'confirmed') {
      final redirect = data['redirect_url'];
      if (redirect is String && redirect.isNotEmpty) {
        await _finishRedirect(redirect);
      }
    }
    return hasSession;
  }

  /// Follows only the official site's confirmation redirect, so every
  /// domain cookie on the chain lands.
  Future<void> _finishRedirect(String value) async {
    var url = Uri.parse('$_kBase/').resolve(value);
    for (var hop = 0; hop < 5; hop++) {
      if (!url.isScheme('https') || url.host != 'hongguoduanju.com') {
        throw HongguoLoginFailure(t.hongguo.loginUnsupportedSite);
      }
      final (request, response) = await _send(url);
      if (response.statusCode >= 300 && response.statusCode < 400) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await _drain(request, response);
        if (location == null) {
          throw HongguoLoginFailure(t.hongguo.loginInvalidConfirmUrl);
        }
        url = url.resolve(location);
        continue;
      }
      await _drain(request, response);
      if (response.statusCode ~/ 100 != 2) {
        throw HongguoLoginFailure(t.hongguo.loginConfirmHttpFailed(code: response.statusCode));
      }
      return;
    }
    throw HongguoLoginFailure(t.hongguo.loginTooManyRedirects);
  }

  /// Empties a redirect hop's body so the connection can be reused, under the
  /// same read timeout `_call` keeps: the connect timeout only covers the
  /// headers, and a stalled body here would hang `poll()` with the QR's two
  /// second loop politely skipping forever — the stalled read's socket goes
  /// down with the ask, not on the server's schedule.
  static Future<void> _drain(HttpClientRequest request, HttpClientResponse response) async {
    try {
      await response.drain<void>().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      request.abort();
      throw HongguoLoginFailure(t.hongguo.loginResponseTimeout);
    } on Object {
      // `_call`'s same mid-transfer rule: a body that dies wears the
      // module's word, not the engine's SocketException.
      request.abort();
      throw HongguoLoginFailure(t.hongguo.loginNetworkFailed);
    }
  }

  /// Mixes a field the way the web passport expects: each UTF-8 byte
  /// xored with 5, written as two hex digits.
  static String _mix(String value) =>
      utf8.encode(value).map((byte) => ((byte & 0xFF) ^ 0x05).toRadixString(16).padLeft(2, '0')).join();

  /// Sends the login code to [number] (`138…` mainland, `+区号 号码`
  /// elsewhere). The QR fetch warms the CSRF cookie when the session has
  /// none yet.
  Future<({String maskedMobile, int retrySeconds})> sendCode(String number) async {
    if (_cookie('passport_csrf_token') == null) {
      await qr();
    }
    _mobile = number.startsWith('+') ? number : '+86 $number';
    final data = _checked(
      await _call(
        '/passport/web/send_code/',
        data: {'mobile': _mix(_mobile), 'type': _mix('24'), 'mix_mode': '1', 'fixed_mix_mode': '1'},
      ),
    );
    _codeSent = true;
    final masked = data['mobile'] is String && (data['mobile']! as String).isNotEmpty
        ? data['mobile']! as String
        : t.hongguo.maskedPhoneFallback;
    final retry = data['retry_time'] is num ? (data['retry_time']! as num).toInt() : 60;
    return (maskedMobile: masked, retrySeconds: retry);
  }

  /// Verifies [code]; answers whether the session cookie landed.
  Future<bool> verifyCode(String code) async {
    if (!_codeSent) {
      throw HongguoLoginFailure(t.hongguo.codeNotSent);
    }
    _checked(
      await _call(
        '/passport/web/sms_login/',
        data: {
          'mobile': _mix(_mobile),
          'code': _mix(code),
          'login_only': 'true',
          'mix_mode': '1',
          'fixed_mix_mode': '1',
        },
      ),
    );
    return hasSession;
  }

  bool get hasSession => _cookie('sessionid') != null || _cookie('sessionid_ss') != null;

  /// The confirmed login's cookies, as the account endpoints' `Cookie`
  /// header. Call after [poll] answered true.
  Future<String> credentials() async {
    if (!hasSession) {
      throw HongguoLoginFailure(t.hongguo.loginStateNotReady);
    }
    _checked(await _call('/passport/account/info/v2/'));
    return _cookies.where((cookie) => cookie.alive).map((cookie) => '${cookie.name}=${cookie.value}').join('; ');
  }
}

/// A login step the platform refused, safe to show as sent.
final class HongguoLoginFailure implements Exception {
  /// Creates the failure.
  const HongguoLoginFailure(this.message);

  /// One line on what went wrong.
  final String message;

  @override
  String toString() => message;
}
