import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderListenableSelect;
import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:live_storage/live_storage.dart' show StoragePrefs;

import 'package:pure_live/app/app.dart'
    show appProxyEndpoint, networkFactoryProvider, proxySettingsProvider, systemProxyProvider;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart' show hongguoFailureText;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_account.dart'
    show
        HongguoAccountClient,
        HongguoAccountFailure,
        HongguoCloudFavorite,
        HongguoCloudProgress,
        HongguoCloudReservation,
        HongguoCredentials,
        HongguoProfile;
import 'package:pure_live/modules/hongguo/official/hongguo_home_feed.dart' show HongguoHomeFeed, HongguoHomeFeedFailure;
import 'package:pure_live/modules/hongguo/official/hongguo_web_login.dart'
    show HongguoLoginFailure, HongguoQrCode, HongguoWebLogin;
import 'package:pure_live/modules/hongguo/settings/hongguo_session_prefs.dart' show hongguoSubmittedReservationsProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hongguo_account_state.g.dart';

const String _kCredentialsKey = 'hongguo.account.credentials';

/// The account session: the confirmed credentials and the profile they
/// answer, or the signed-out state.
@immutable
final class HongguoAccountState {
  /// Creates the state.
  const HongguoAccountState({this.credentials, this.profile, this.loading = false, this.error});

  /// The confirmed login, or null when signed out.
  final HongguoCredentials? credentials;

  /// The signed-in viewer, once read.
  final HongguoProfile? profile;

  /// Whether a sign-in or profile read is in flight.
  final bool loading;

  /// The last session failure, when one happened.
  final String? error;

  /// Whether a login is held.
  bool get signedIn => credentials != null && credentials!.cookie.isNotEmpty;
}

/// Owns the sign-in: restoring a stored login, settling a fresh QR
/// confirmation, reading the profile, and signing out.
///
/// Base, not final: a test substitutes a memory state, since neither the
/// store nor the transport runs under the widget test's clock.
@Riverpod(keepAlive: true, name: 'hongguoAccountProvider')
base class HongguoAccountController extends _$HongguoAccountController {
  /// Monotonic session token: every sign-in and sign-out bumps it, so a
  /// session write that was in flight when the session moved stays dead.
  int _sessionEpoch = 0;

  /// The profile re-read's run gate: a late answer from an overlapping ask
  /// must not repaint the newer answer's state (the shelves' own gate).
  int _profileGeneration = 0;

  @override
  HongguoAccountState build() {
    final stored = _readStored();
    if (stored == null) return const HongguoAccountState();
    return HongguoAccountState(credentials: stored, loading: true);
  }

  static HongguoCredentials? _readStored() {
    try {
      final raw = StoragePrefs.getString(_kCredentialsKey);
      if (raw == null || raw.isEmpty) return null;
      return HongguoCredentials.fromJson(raw);
    } on Object {
      return null;
    }
  }

  /// Reads (or re-reads) the held login's profile; a login the platform
  /// refuses is signed out.
  Future<void> refreshProfile() async {
    final credentials = state.credentials;
    if (credentials == null) return;
    // Two overlapping asks (the start self-check and a pull-to-refresh) must
    // not let the older answer's failure stamp an error over the newer one's
    // fresh success — the shelves' own run-gate rule, one shelf up here.
    final run = ++_profileGeneration;
    state = HongguoAccountState(credentials: credentials, profile: state.profile, loading: true);
    try {
      final profile = await ref.read(hongguoAccountClientProvider).profile(credentials);
      // A sign-out or a fresh sign-in while the read was under way owns the
      // state; the late answer must not sign the viewer back in.
      if (!ref.mounted || run != _profileGeneration || state.credentials != credentials) return;
      state = HongguoAccountState(credentials: credentials, profile: profile);
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || run != _profileGeneration || state.credentials != credentials) return;
      if (error is HongguoAccountFailure && error.requiresRelogin) {
        await signOut();
        // A sign-in settling inside the sign-out's await owns the state; the
        // forced walk-out must not sign the fresh login out with it.
        if (!ref.mounted || state.credentials != null) return;
        state = HongguoAccountState(error: hongguoFailureText(error));
        return;
      }
      state = HongguoAccountState(credentials: credentials, profile: state.profile, error: hongguoFailureText(error));
    }
  }

  /// A fresh QR confirmation to settle: the website login's cookie becomes
  /// the account credentials, on a device identity of its own.
  Future<void> signIn(HongguoWebLogin login) async {
    final epoch = ++_sessionEpoch;
    state = const HongguoAccountState(loading: true);
    try {
      final cookie = await login.credentials();
      final credentials = HongguoCredentials(cookie: cookie);
      final profile = await ref.read(hongguoAccountClientProvider).profile(credentials);
      // A sign-out (or another sign-in) settling while this one ran owns the
      // state and the storage; the late answer must not sign the viewer back
      // in — the same rule refreshProfile's identity checks enforce for reads.
      if (!ref.mounted || epoch != _sessionEpoch) return;
      state = HongguoAccountState(credentials: credentials, profile: profile);
      try {
        unawaited(
          StoragePrefs.setString(_kCredentialsKey, credentials.toJson()).catchError((Object error) {
            // A closed store loses the login; the next sign-in writes again —
            // but the loss speaks (the shelf persist's rule).
            appLog.forCategory('hongguo.account').warning('the sign-in failed to persist', fields: {'error': '$error'});
            return false;
          }),
        );
      } on Object {
        // A closed store loses the login; the next sign-in writes again.
      }
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || epoch != _sessionEpoch) return;
      state = HongguoAccountState(error: hongguoFailureText(error));
    }
  }

  /// Signs out; the local shelves stay untouched, while every cloud shelf
  /// cache is invalidated so no row from this account survives the session.
  Future<void> signOut() async {
    // An in-flight sign-in that lands after this must stay dead, or the
    // explicit walk-out would be silently reverted by its own late answer.
    _sessionEpoch++;
    state = const HongguoAccountState();
    ref
      ..invalidate(hongguoAccountFavoritesProvider)
      ..invalidate(hongguoReservationsProvider)
      ..invalidate(hongguoAccountHistoryProvider);
    ref.read(hongguoSubmittedReservationsProvider.notifier).clear();
    try {
      unawaited(
        StoragePrefs.remove(_kCredentialsKey).catchError((Object error) {
          // A closed store keeps the stale login; the next start re-reads it —
          // and the walk-out that didn't land speaks.
          appLog.forCategory('hongguo.account').warning('the sign-out failed to persist', fields: {'error': '$error'});
          return false;
        }),
      );
    } on Object {
      // A closed store keeps the stale login; the next start re-reads it.
    }
  }
}

/// The account client, over the shared transport.
@Riverpod(keepAlive: true)
HongguoAccountClient hongguoAccountClient(Ref ref) {
  return HongguoAccountClient(http: ref.watch(networkFactoryProvider).create(profile: ClientProfile.api));
}

/// One QR login session in flight: the code to show, its expiry, and the
/// poll loop's state. The controller lives as long as the container — a
/// plain Notifier is not auto-dispose — so the session's client disposes
/// with it, not when the account view leaves.
///
/// Base, not final: a test scripts the passport's answers, since neither
/// the store nor the transport runs under the widget test's clock.
@Riverpod(keepAlive: true, name: 'hongguoLoginSessionProvider')
base class HongguoLoginSessionController extends _$HongguoLoginSessionController {
  HongguoWebLogin? _login;

  @override
  ({HongguoQrCode? qr, bool polling, String? error}) build() {
    ref.onDispose(() {
      _login?.dispose();
      _login = null;
    });
    return (qr: null, polling: false, error: null);
  }

  /// A fresh login session over the app's proxy, when one is in force.
  HongguoWebLogin _newLogin() {
    final endpoint = appProxyEndpoint(ref.read(proxySettingsProvider), ref.read(systemProxyProvider));
    return HongguoWebLogin(proxy: endpoint == null ? null : '${endpoint.host}:${endpoint.port}');
  }

  HongguoWebLogin _ensureLogin() => _login ??= _newLogin();

  /// Guards [load]'s two state writes: the refresh button is not single-
  /// flight and the phone page re-enters while `qr == null`, so one load's
  /// late answer (or its disposed transport's error) must not overwrite a
  /// fresher load's code — a stale QR on screen is one the poll loop no
  /// longer drives, and scanning it can never settle.
  int _loadGeneration = 0;

  /// Fetches a fresh QR code.
  Future<void> load() async {
    final generation = ++_loadGeneration;
    _login?.dispose();
    _login = _newLogin();
    state = (qr: null, polling: false, error: null);
    try {
      final qr = await _login!.qr();
      if (!ref.mounted || generation != _loadGeneration) return;
      state = (qr: qr, polling: false, error: null);
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || generation != _loadGeneration) return;
      state = (
        qr: null,
        polling: false,
        error: error is HongguoLoginFailure ? error.message : hongguoFailureText(error),
      );
    }
  }

  /// Sends the login code to [number] over the same website passport the QR
  /// flow uses — the account's second way in, without a second sign-in path.
  Future<({String maskedMobile, int retrySeconds})> sendCode(String number) async {
    final generation = _loadGeneration;
    try {
      final sent = await _ensureLogin().sendCode(number);
      // The success settles the sheet the same way its failure does: a
      // refresh that swapped the session mid-ask owns the state, and this
      // ask's clear must not wipe the fresh code it is about to show. The
      // QR stays too — the poll loop is still driving it, and flipping back
      // to the code tab must not reload it (poll()'s own writes keep the
      // code for the same reason).
      if (ref.mounted && generation == _loadGeneration) state = (qr: state.qr, polling: false, error: null);
      return sent;
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      final message = error is HongguoLoginFailure ? error.message : hongguoFailureText(error);
      // A refresh that swapped the session mid-ask owns the state: its code,
      // not this ask's transport words, belongs on the sheet. The throw below
      // still reaches the form for its own line. The QR stays — the poll
      // loop is still driving it (poll()'s own writes keep the code).
      if (ref.mounted && generation == _loadGeneration) state = (qr: state.qr, polling: false, error: message);
      throw HongguoLoginFailure(message);
    }
  }

  /// Verifies [code]; a settled session signs the account in.
  Future<void> verifyCode(String code) async {
    final login = _ensureLogin();
    // A tap that lands while the last verify still runs skips its turn —
    // two concurrent verifies would drive two sign-ins whose settles
    // interleave (poll() below runs the same gate for the same reason).
    // The skip surfaces as a failure, not a bare return: the QR poll loop
    // keeps `polling` lit every other second while the phone form is open,
    // and a silent return reads to the form as a tap that did nothing.
    if (state.polling) throw HongguoLoginFailure(t.hongguo.loginVerifyBusy);
    final generation = _loadGeneration;
    // The QR stays on the sheet: the poll loop keeps driving it while this
    // verify runs (a tick under `polling` only skips its turn), so flipping
    // back to the code tab must not reload it (poll()'s own writes keep the
    // code for the same reason).
    state = (qr: state.qr, polling: true, error: null);
    try {
      final settled = await login.verifyCode(code);
      if (!settled) throw HongguoLoginFailure(t.hongguo.loginSessionMissing);
      await ref.read(hongguoAccountProvider.notifier).signIn(login);
      login.dispose();
      if (identical(_login, login)) _login = null;
      // Same rule as sendCode's success: a refresh that swapped the session
      // mid-ask owns the screen.
      if (ref.mounted && generation == _loadGeneration) state = (qr: null, polling: false, error: null);
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      final message = error is HongguoLoginFailure ? error.message : hongguoFailureText(error);
      // A refresh that swapped the session mid-ask owns the state (sendCode's
      // same rule); the throw below still reaches the form for its own line.
      // The QR stays — the poll loop is still driving it (poll()'s own
      // writes keep the code).
      if (ref.mounted && generation == _loadGeneration) state = (qr: state.qr, polling: false, error: message);
      throw HongguoLoginFailure(message);
    }
  }

  /// Polls the code once; on confirmation the account session is settled.
  /// Answers whether the poll loop may stop: a session with nothing to ask
  /// ends it, but a tick that lands while the last ask still runs only
  /// skips its turn — answering stop there would let one slow answer kill
  /// the whole loop.
  Future<bool> poll() async {
    final login = _login;
    if (login == null) return true;
    if (state.polling) return false;
    final generation = _loadGeneration;
    state = (qr: state.qr, polling: true, error: null);
    try {
      final confirmed = await login.poll();
      if (!confirmed) {
        if (ref.mounted && generation == _loadGeneration) state = (qr: state.qr, polling: false, error: null);
        return false;
      }
      await ref.read(hongguoAccountProvider.notifier).signIn(login);
      login.dispose();
      // A refresh that ran inside the poll's await may have swapped a new
      // session in; only the session this poll drove goes.
      if (identical(_login, login)) _login = null;
      // Same rule as sendCode's success: the settled session's clear must
      // not wipe the fresh code a mid-poll refresh is about to show.
      if (ref.mounted && generation == _loadGeneration) state = (qr: null, polling: false, error: null);
      return true;
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      // A refresh that swapped the session mid-ask owns the state (sendCode's
      // same rule): the disposed transport's error must not land on the fresh
      // code's screen, and the walk must go on for it — a true here would end
      // the page's poll loop with nobody driving the code the refresh is
      // about to show.
      if (!ref.mounted || generation != _loadGeneration) return false;
      state = (
        qr: state.qr,
        polling: false,
        error: error is HongguoLoginFailure ? error.message : hongguoFailureText(error),
      );
      return true;
    }
  }
}

/// One account shelf's state: its rows and the ask's shape. `read` says the
/// shelf's read answered at least once — an empty list after it is the
/// cloud's answer, not a shelf nobody has asked yet.
typedef HongguoAccountListState<T> = ({List<T> items, bool loading, bool read, String? error});

// One constant per shelf, not one shared `Object?` row: a record of
// `List<Object?>` is not a subtype of a record of `List<HongguoCloudFavorite>`,
// so a shared constant had to be cast at every read and the cast threw.
const HongguoAccountListState<HongguoCloudFavorite> _idleFavorites = (
  items: [],
  loading: false,
  read: false,
  error: null,
);
const HongguoAccountListState<HongguoCloudProgress> _idleHistory = (
  items: [],
  loading: false,
  read: false,
  error: null,
);

/// Credential identity key for shelf isolation: cookie + device, watched with
/// `select` so profile loading ticks never reset shelves and a new account
/// (or sign-out) always changes the key.
String _credentialKeyOf(HongguoAccountState state) {
  final credentials = state.credentials;
  if (credentials == null || credentials.cookie.isEmpty) return '';
  return '${credentials.cookie}|${credentials.deviceId}';
}

/// The account favorites shelf.
@Riverpod(keepAlive: true, name: 'hongguoAccountFavoritesProvider')

final class HongguoAccountFavoritesController extends _$HongguoAccountFavoritesController {
  // A late answer must not write: a refresh overlapped with another (a
  // setFavorite's read-back under a pull-to-refresh) lets the slower ask
  // repaint a shelf the faster ask already answered.
  int _generation = 0;
  String? _credentialKey;
  bool _writing = false;
  HongguoAccountListState<HongguoCloudFavorite> _last = _idleFavorites;

  void _write(HongguoAccountListState<HongguoCloudFavorite> next) {
    _last = next;
    state = next;
  }

  @override
  HongguoAccountListState<HongguoCloudFavorite> build() {
    final credKey = ref.watch(hongguoAccountProvider.select<String>(_credentialKeyOf));
    if (_credentialKey != credKey) {
      _credentialKey = credKey;
      _generation++;
      if (credKey.isNotEmpty) {
        unawaited(Future.microtask(() async {
          if (!ref.mounted || _credentialKey != credKey) return;
          await refresh();
        }));
      }
      _last = _idleFavorites;
    }
    return _last;
  }

  /// Reads the shelf again.
  Future<void> refresh() async {
    final run = ++_generation;
    final credentials = ref.read(hongguoAccountProvider).credentials;
    if (credentials == null || credentials.cookie.isEmpty) {
      _write(_idleFavorites);
      return;
    }
    final cookie = credentials.cookie;
    _write((items: _last.items, loading: true, read: _last.read, error: null));
    try {
      final items = await ref.read(hongguoAccountClientProvider).favorites(credentials);
      if (!ref.mounted || run != _generation || _credentialKey == null) return;
      if (ref.read(hongguoAccountProvider).credentials?.cookie != cookie) return;
      _write((items: items, loading: false, read: true, error: null));
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || run != _generation) return;
      if (ref.read(hongguoAccountProvider).credentials?.cookie != cookie) return;
      _write((items: _last.items, loading: false, read: _last.read, error: hongguoFailureText(error)));
    }
  }

  /// Adds or removes the series on the cloud shelf and reads the shelf back.
  ///
  /// Returns true ONLY when the post-write list read succeeded and contains
  /// the expected membership (`present == add`). Single-flight: a second tap
  /// while one write is in flight returns false without posting again.
  Future<bool> setFavorite(HongguoSeries series, {required bool add}) async {
    if (_writing) return false;
    final credentials = ref.read(hongguoAccountProvider).credentials;
    if (credentials == null || credentials.cookie.isEmpty) return false;
    final cookie = credentials.cookie;
    _writing = true;
    try {
      await ref.read(hongguoAccountClientProvider).setFavorite(credentials, series.seriesId, add: add);
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      return false;
    } finally {
      _writing = false;
    }
    await refresh();
    if (!ref.mounted) return false;
    if (ref.read(hongguoAccountProvider).credentials?.cookie != cookie) return false;
    if (_last.loading || _last.error != null || !_last.read) return false;
    final present = _last.items.any((row) => row.series.seriesId == series.seriesId);
    return present == add;
  }
}

/// The cloud watch history.
@Riverpod(name: 'hongguoAccountHistoryProvider')
final class HongguoAccountHistoryController extends _$HongguoAccountHistoryController {
  // A late answer must not write (favorites shelf precedent).
  int _generation = 0;
  String? _credentialKey;
  HongguoAccountListState<HongguoCloudProgress> _last = _idleHistory;

  void _write(HongguoAccountListState<HongguoCloudProgress> next) {
    _last = next;
    state = next;
  }

  @override
  HongguoAccountListState<HongguoCloudProgress> build() {
    final credKey = ref.watch(hongguoAccountProvider.select<String>(_credentialKeyOf));
    if (_credentialKey != credKey) {
      _credentialKey = credKey;
      _generation++;
      if (credKey.isNotEmpty) {
        unawaited(Future.microtask(() async {
          if (!ref.mounted || _credentialKey != credKey) return;
          await refresh();
        }));
      }
      _last = _idleHistory;
    }
    return _last;
  }

  /// Reads the history again.
  Future<void> refresh() async {
    final run = ++_generation;
    final credentials = ref.read(hongguoAccountProvider).credentials;
    if (credentials == null || credentials.cookie.isEmpty) {
      _write(_idleHistory);
      return;
    }
    final cookie = credentials.cookie;
    _write((items: _last.items, loading: true, read: _last.read, error: null));
    try {
      final items = await ref.read(hongguoAccountClientProvider).history(credentials);
      if (!ref.mounted || run != _generation) return;
      if (ref.read(hongguoAccountProvider).credentials?.cookie != cookie) return;
      _write((items: items, loading: false, read: true, error: null));
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || run != _generation) return;
      if (ref.read(hongguoAccountProvider).credentials?.cookie != cookie) return;
      _write((items: _last.items, loading: false, read: _last.read, error: hongguoFailureText(error)));
    }
  }
}

/// Both reservation shelves at once.
typedef HongguoReservationsState = ({
  List<HongguoCloudReservation> online,
  List<HongguoCloudReservation> upcoming,
  bool loading,
  bool read,
  String? error,
});

const HongguoReservationsState _idleReservations = (
  online: [],
  upcoming: [],
  loading: false,
  read: false,
  error: null,
);

/// The account's reservations, premiered and waiting.
@Riverpod(keepAlive: true, name: 'hongguoReservationsProvider')

final class HongguoReservationsController extends _$HongguoReservationsController {
  // A late answer must not write (favorites shelf precedent).
  int _generation = 0;
  String? _credentialKey;
  HongguoReservationsState _last = _idleReservations;

  void _write(HongguoReservationsState next) {
    _last = next;
    state = next;
  }

  @override
  HongguoReservationsState build() {
    final credKey = ref.watch(hongguoAccountProvider.select<String>(_credentialKeyOf));
    if (_credentialKey != credKey) {
      _credentialKey = credKey;
      _generation++;
      if (credKey.isNotEmpty) {
        unawaited(Future.microtask(() async {
          if (!ref.mounted || _credentialKey != credKey) return;
          await refresh();
        }));
      }
      _last = _idleReservations;
    }
    return _last;
  }

  /// Reads both shelves again.
  Future<void> refresh() async {
    final run = ++_generation;
    final credentials = ref.read(hongguoAccountProvider).credentials;
    if (credentials == null || credentials.cookie.isEmpty) {
      _write(_idleReservations);
      ref.read(hongguoSubmittedReservationsProvider.notifier).clear();
      return;
    }
    final cookie = credentials.cookie;
    _write((online: _last.online, upcoming: _last.upcoming, loading: true, read: _last.read, error: null));
    try {
      final client = ref.read(hongguoAccountClientProvider);
      final online = await client.reservations(credentials, online: true);
      final upcoming = await client.reservations(credentials, online: false);
      if (!ref.mounted || run != _generation) return;
      if (ref.read(hongguoAccountProvider).credentials?.cookie != cookie) return;
      _write((online: online, upcoming: upcoming, loading: false, read: true, error: null));
      ref.read(hongguoSubmittedReservationsProvider.notifier).reconcile([
        for (final row in online) row.series.seriesId,
        for (final row in upcoming) row.series.seriesId,
      ]);
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || run != _generation) return;
      if (ref.read(hongguoAccountProvider).credentials?.cookie != cookie) return;
      _write((
        online: _last.online,
        upcoming: _last.upcoming,
        loading: false,
        read: _last.read,
        error: hongguoFailureText(error),
      ));
    }
  }
}

/// The home feed: the genre held, its rows, the dramas the viewer said
/// 不感兴趣 to this session, and the ask's shape. Switching the genre starts
/// a fresh feed session, as the reference does.
typedef HongguoHomeState = ({
  HongguoGenre? genre,
  List<HongguoSeries> items,
  Set<String> dismissed,
  bool loading,
  String? error,
});

/// The 首页 feed: cross-genre by default, one shelf's own feed when a genre
/// is chosen; 换一批 walks the session cursor.
@Riverpod(name: 'hongguoHomeProvider')
final class HongguoHomeController extends _$HongguoHomeController {
  HongguoHomeFeed? _feed;
  HongguoGenre? _genre;
  int _generation = 0;
  String? _feedCookie;
  HongguoHomeState _last = (genre: null, items: const [], dismissed: const {}, loading: false, error: null);
  // 不感兴趣: the dramas put away this session, by id, with the row each
  // stood at so an undo puts it back where the viewer skipped it.
  final Map<String, HongguoSeries> _dismissed = {};
  final Map<String, int> _dismissedAt = {};

  void _write(HongguoHomeState next) {
    _last = next;
    state = next;
  }

  @override
  HongguoHomeState build() {
    final cookie = ref.watch(hongguoAccountProvider.select<String>((s) => s.credentials?.cookie ?? ''));
    final previousCookie = _feedCookie;
    if (previousCookie != cookie) {
      _feedCookie = cookie;
      if (previousCookie != null) {
        // Identity changed after the feed already had a session: a cursor
        // minted under the old cookie must not continue paging under the
        // new one. Start a fresh first batch.
        _feed = null;
        _generation++;
        final genre = _last.genre;
        _last = (genre: genre, items: const [], dismissed: _last.dismissed, loading: true, error: null);
        unawaited(Future.microtask(() async {
          if (!ref.mounted || _feedCookie != cookie) return;
          await _load(genre);
        }));
      }
    }
    return _last;
  }

  /// Loads the first batch of the genre (null for the cross-genre feed).
  Future<void> open(HongguoGenre? genre) {
    if (_last.genre == genre && (_last.items.isNotEmpty || _last.loading || _last.error != null)) return Future.value();
    return _load(genre);
  }

  /// The next batch of the held feed. The feed's credential is refreshed from
  /// the live account state inside `_load` before every request.
  Future<void> loadMore() {
    if (_last.loading || _feed == null) return Future.value();
    return _load(_last.genre, keep: true);
  }

  /// Runs the held feed from its first batch.
  Future<void> retry() => _load(_last.genre);

  /// Puts [seriesId] away for this session — 不感兴趣 — wherever it stands in
  /// the held feed; a batch that arrives later never brings it back.
  void dismiss(String seriesId) {
    final items = _last.items;
    final at = items.indexWhere((item) => item.seriesId == seriesId);
    if (at < 0 || _dismissed.containsKey(seriesId)) return;
    _dismissed[seriesId] = items[at];
    _dismissedAt[seriesId] = at;
    _write((
      genre: _last.genre,
      items: [...items.take(at), ...items.skip(at + 1)],
      dismissed: {..._last.dismissed, seriesId},
      loading: _last.loading,
      error: _last.error,
    ));
  }

  /// Takes 不感兴趣 back: the drama returns to the row it was put away from.
  void undoDismiss(String seriesId) {
    final series = _dismissed.remove(seriesId);
    if (series == null) return;
    final at = (_dismissedAt.remove(seriesId) ?? 0).clamp(0, _last.items.length);
    _write((
      genre: _last.genre,
      items: [..._last.items.take(at), series, ..._last.items.skip(at)],
      dismissed: {..._last.dismissed}..remove(seriesId),
      loading: _last.loading,
      error: _last.error,
    ));
  }

  Future<void> _load(HongguoGenre? genre, {bool keep = false}) async {
    final generation = ++_generation;
    if (!keep) {
      _feed = null;
      _genre = genre;
    }
    final credentials = ref.read(hongguoAccountProvider).credentials;
    final cookie = credentials?.cookie ?? '';
    _feedCookie = cookie;
    final feed = (_feed ??= HongguoHomeFeed(
      http: ref.read(networkFactoryProvider).create(profile: ClientProfile.api),
    ))..account = credentials;
    if (_genre != genre) _genre = genre;
    _write((
      genre: genre,
      items: keep ? _last.items : const [],
      dismissed: _last.dismissed,
      loading: true,
      error: null,
    ));
    try {
      final items = await feed.page(genre);
      if (!ref.mounted || generation != _generation) return;
      if ((_feedCookie ?? '') != cookie || (ref.read(hongguoAccountProvider).credentials?.cookie ?? '') != cookie) return;
      // A batch never brings back a drama the viewer put away this session.
      final fresh = [
        for (final item in items)
          if (!_dismissed.containsKey(item.seriesId)) item,
      ];
      _write((
        genre: genre,
        items: keep ? [..._last.items, ...fresh] : fresh,
        dismissed: _last.dismissed,
        loading: false,
        error: null,
      ));
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || generation != _generation) return;
      if ((ref.read(hongguoAccountProvider).credentials?.cookie ?? '') != cookie) return;
      _write((
        genre: genre,
        items: _last.items,
        dismissed: _last.dismissed,
        loading: false,
        error: error is HongguoHomeFeedFailure ? error.message : hongguoFailureText(error),
      ));
    }
  }
}
