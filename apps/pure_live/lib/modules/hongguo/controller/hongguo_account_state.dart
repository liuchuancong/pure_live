import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:live_storage/live_storage.dart' show StoragePrefs;

import 'package:pure_live/app/app.dart'
    show appProxyEndpoint, networkFactoryProvider, proxySettingsProvider, systemProxyProvider;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/controller/hongguo_client.dart' show hongguoFailureText;
import 'package:pure_live/modules/hongguo/controller/hongguo_models.dart';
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
base class HongguoAccountController extends Notifier<HongguoAccountState> {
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

  /// Signs out; the local shelves stay untouched.
  Future<void> signOut() async {
    // An in-flight sign-in that lands after this must stay dead, or the
    // explicit walk-out would be silently reverted by its own late answer.
    _sessionEpoch++;
    state = const HongguoAccountState();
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

/// The account session.
final hongguoAccountProvider = NotifierProvider<HongguoAccountController, HongguoAccountState>(
  HongguoAccountController.new,
);

/// The account client, over the shared transport.
final hongguoAccountClientProvider = Provider<HongguoAccountClient>((ref) {
  return HongguoAccountClient(http: ref.watch(networkFactoryProvider).create(profile: ClientProfile.api));
});

/// One QR login session in flight: the code to show, its expiry, and the
/// poll loop's state. The controller lives as long as the container — a
/// plain Notifier is not auto-dispose — so the session's client disposes
/// with it, not when the account view leaves.
///
/// Base, not final: a test scripts the passport's answers, since neither
/// the store nor the transport runs under the widget test's clock.
base class HongguoLoginSessionController extends Notifier<({HongguoQrCode? qr, bool polling, String? error})> {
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

/// The QR login session in flight.
final hongguoLoginSessionProvider =
    NotifierProvider<HongguoLoginSessionController, ({HongguoQrCode? qr, bool polling, String? error})>(
      HongguoLoginSessionController.new,
    );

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

/// The account favorites shelf.
final class HongguoAccountFavoritesController extends Notifier<HongguoAccountListState<HongguoCloudFavorite>> {
  // A late answer must not write: a refresh overlapped with another (a
  // setFavorite's read-back under a pull-to-refresh) lets the slower ask
  // repaint a shelf the faster ask already answered.
  int _generation = 0;

  @override
  HongguoAccountListState<HongguoCloudFavorite> build() => _idleFavorites;

  /// Reads the shelf again.
  Future<void> refresh() async {
    final run = ++_generation;
    final account = ref.read(hongguoAccountProvider);
    final credentials = account.credentials;
    if (credentials == null) {
      state = _idleFavorites;
      return;
    }
    state = (items: state.items, loading: true, read: state.read, error: null);
    try {
      final items = await ref.read(hongguoAccountClientProvider).favorites(credentials);
      if (!ref.mounted || run != _generation) return;
      state = (items: items, loading: false, read: true, error: null);
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || run != _generation) return;
      state = (items: state.items, loading: false, read: state.read, error: hongguoFailureText(error));
    }
  }

  /// Adds or removes the series on the cloud shelf. Answers whether the
  /// write itself went through: the platform only acknowledges, so the
  /// shelf read-back decides what the shelf shows — the answer is what the
  /// button's own feedback has to go on, so a refused write is not
  /// reported as a done deal.
  Future<bool> setFavorite(HongguoSeries series, {required bool add}) async {
    final credentials = ref.read(hongguoAccountProvider).credentials;
    if (credentials == null) return false;
    try {
      await ref.read(hongguoAccountClientProvider).setFavorite(credentials, series.seriesId, add: add);
    } on Object catch (error) {
      // The platform only acknowledges anyway; the shelf read-back decides.
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      return false;
    }
    await refresh();
    return true;
  }
}

/// The account favorites shelf.
final hongguoAccountFavoritesProvider =
    NotifierProvider<HongguoAccountFavoritesController, HongguoAccountListState<HongguoCloudFavorite>>(
      HongguoAccountFavoritesController.new,
    );

/// The cloud watch history.
final class HongguoAccountHistoryController extends Notifier<HongguoAccountListState<HongguoCloudProgress>> {
  // A late answer must not write (favorites shelf precedent).
  int _generation = 0;

  @override
  HongguoAccountListState<HongguoCloudProgress> build() => _idleHistory;

  /// Reads the history again.
  Future<void> refresh() async {
    final run = ++_generation;
    final credentials = ref.read(hongguoAccountProvider).credentials;
    if (credentials == null) {
      state = _idleHistory;
      return;
    }
    state = (items: state.items, loading: true, read: state.read, error: null);
    try {
      final items = await ref.read(hongguoAccountClientProvider).history(credentials);
      if (!ref.mounted || run != _generation) return;
      state = (items: items, loading: false, read: true, error: null);
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || run != _generation) return;
      state = (items: state.items, loading: false, read: state.read, error: hongguoFailureText(error));
    }
  }
}

/// The cloud watch history.
final hongguoAccountHistoryProvider =
    NotifierProvider<HongguoAccountHistoryController, HongguoAccountListState<HongguoCloudProgress>>(
      HongguoAccountHistoryController.new,
    );

/// Both reservation shelves at once.
typedef HongguoReservationsState = ({
  List<HongguoCloudReservation> online,
  List<HongguoCloudReservation> upcoming,
  bool loading,
  bool read,
  String? error,
});

/// The account's reservations, premiered and waiting.
final class HongguoReservationsController extends Notifier<HongguoReservationsState> {
  // A late answer must not write (favorites shelf precedent).
  int _generation = 0;

  @override
  HongguoReservationsState build() => (online: const [], upcoming: const [], loading: false, read: false, error: null);

  /// Reads both shelves again.
  Future<void> refresh() async {
    final run = ++_generation;
    final credentials = ref.read(hongguoAccountProvider).credentials;
    if (credentials == null) {
      state = (online: const [], upcoming: const [], loading: false, read: false, error: null);
      return;
    }
    state = (online: state.online, upcoming: state.upcoming, loading: true, read: state.read, error: null);
    try {
      final client = ref.read(hongguoAccountClientProvider);
      final online = await client.reservations(credentials, online: true);
      final upcoming = await client.reservations(credentials, online: false);
      if (!ref.mounted || run != _generation) return;
      state = (online: online, upcoming: upcoming, loading: false, read: true, error: null);
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || run != _generation) return;
      state = (
        online: state.online,
        upcoming: state.upcoming,
        loading: false,
        read: state.read,
        error: hongguoFailureText(error),
      );
    }
  }
}

/// The account's reservations.
final hongguoReservationsProvider = NotifierProvider<HongguoReservationsController, HongguoReservationsState>(
  HongguoReservationsController.new,
);

/// The home feed: the genre held, its rows and the ask's shape. Switching
/// the genre starts a fresh feed session, as the reference does.
typedef HongguoHomeState = ({HongguoGenre? genre, List<HongguoSeries> items, bool loading, String? error});

/// The 首页 feed: cross-genre by default, one shelf's own feed when a genre
/// is chosen; 换一批 walks the session cursor.
final class HongguoHomeController extends Notifier<HongguoHomeState> {
  HongguoHomeFeed? _feed;
  HongguoGenre? _genre;
  int _generation = 0;

  @override
  HongguoHomeState build() => (genre: null, items: const [], loading: false, error: null);

  /// Loads the first batch of the genre (null for the cross-genre feed).
  ///
  /// A batch already held, or one still in flight, answers at once; a feed
  /// that failed waits for the viewer's retry rather than asking again on
  /// every rebuild of the page that holds it.
  Future<void> open(HongguoGenre? genre) {
    if (state.genre == genre && (state.items.isNotEmpty || state.loading || state.error != null)) return Future.value();
    return _load(genre);
  }

  /// The next batch of the held feed.
  Future<void> loadMore() {
    if (state.loading || _feed == null) return Future.value();
    return _load(state.genre, keep: true);
  }

  /// Runs the held feed from its first batch.
  Future<void> retry() => _load(state.genre);

  Future<void> _load(HongguoGenre? genre, {bool keep = false}) async {
    // A retry while a batch is still under way starts the newer session; the
    // older session's answer, whenever it lands, must stay out.
    final generation = ++_generation;
    if (!keep) {
      _feed = null;
      _genre = genre;
    }
    final feed = _feed ??= HongguoHomeFeed(
      http: ref.read(networkFactoryProvider).create(profile: ClientProfile.api),
      account: ref.read(hongguoAccountProvider).credentials,
    );
    if (_genre != genre) _genre = genre;
    state = (genre: genre, items: keep ? state.items : const [], loading: true, error: null);
    try {
      final items = await feed.page(genre);
      if (!ref.mounted || generation != _generation) return;
      state = (genre: genre, items: keep ? [...state.items, ...items] : items, loading: false, error: null);
    } on Object catch (error) {
      appLog.forCategory('hongguo.account').warning('account operation failed', fields: {'error': '$error'});
      if (!ref.mounted || generation != _generation) return;
      state = (
        genre: genre,
        items: state.items,
        loading: false,
        error: error is HongguoHomeFeedFailure ? error.message : hongguoFailureText(error),
      );
    }
  }
}

/// The home feed.
final hongguoHomeProvider = NotifierProvider<HongguoHomeController, HongguoHomeState>(HongguoHomeController.new);
