// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_reminders.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's reminders, soonest first.
///
/// A reminder is a moment, so the controller arms one timer for the next one
/// rather than polling: the guide can hold a whole night of them and the app
/// wakes exactly as many times as there are reminders. When one comes due the
/// controller says so — the player switches to the channel, the browser shows
/// the toast — and the record leaves the list, because a reminder that has
/// rung is not one the viewer still needs.
///
/// The shelf follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would flatten the
/// restored reminders the next time any reminder is armed or cleared.

@ProviderFor(IptvRemindersController)
final iptvRemindersProvider = IptvRemindersControllerProvider._();

/// The viewer's reminders, soonest first.
///
/// A reminder is a moment, so the controller arms one timer for the next one
/// rather than polling: the guide can hold a whole night of them and the app
/// wakes exactly as many times as there are reminders. When one comes due the
/// controller says so — the player switches to the channel, the browser shows
/// the toast — and the record leaves the list, because a reminder that has
/// rung is not one the viewer still needs.
///
/// The shelf follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would flatten the
/// restored reminders the next time any reminder is armed or cleared.
final class IptvRemindersControllerProvider
    extends $NotifierProvider<IptvRemindersController, List<IptvReminder>> {
  /// The viewer's reminders, soonest first.
  ///
  /// A reminder is a moment, so the controller arms one timer for the next one
  /// rather than polling: the guide can hold a whole night of them and the app
  /// wakes exactly as many times as there are reminders. When one comes due the
  /// controller says so — the player switches to the channel, the browser shows
  /// the toast — and the record leaves the list, because a reminder that has
  /// rung is not one the viewer still needs.
  ///
  /// The shelf follows the store's change stream like the vod shelf: a
  /// restored backup writes this key straight into the store, and a
  /// controller still holding its pre-restore snapshot would flatten the
  /// restored reminders the next time any reminder is armed or cleared.
  IptvRemindersControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvRemindersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvRemindersControllerHash();

  @$internal
  @override
  IptvRemindersController create() => IptvRemindersController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<IptvReminder> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<IptvReminder>>(value),
    );
  }
}

String _$iptvRemindersControllerHash() =>
    r'cd2bd62eda1d56d63ea7d9f09d8999fb758bc6be';

/// The viewer's reminders, soonest first.
///
/// A reminder is a moment, so the controller arms one timer for the next one
/// rather than polling: the guide can hold a whole night of them and the app
/// wakes exactly as many times as there are reminders. When one comes due the
/// controller says so — the player switches to the channel, the browser shows
/// the toast — and the record leaves the list, because a reminder that has
/// rung is not one the viewer still needs.
///
/// The shelf follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would flatten the
/// restored reminders the next time any reminder is armed or cleared.

abstract class _$IptvRemindersController extends $Notifier<List<IptvReminder>> {
  List<IptvReminder> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<IptvReminder>, List<IptvReminder>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<IptvReminder>, List<IptvReminder>>,
              List<IptvReminder>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
