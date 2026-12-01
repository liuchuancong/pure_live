import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_iptv/live_iptv.dart';

final class IptvSourceFailure {
  const IptvSourceFailure({required this.at, this.failure, this.statusCode});

  final DateTime at;
  final IptvImportFailure? failure;
  final int? statusCode;
}

final class IptvSourceUpdates extends Notifier<Map<String, IptvSourceFailure>> {
  @override
  Map<String, IptvSourceFailure> build() => const {};

  void succeeded(String key) {
    if (!state.containsKey(key)) return;
    state = {...state}..remove(key);
  }

  void failed(String key, IptvImportResult? result) {
    if (result == null) return;
    if (result.isImported) {
      succeeded(key);
      return;
    }
    state = {
      ...state,
      key: IptvSourceFailure(at: DateTime.now(), failure: result.failure, statusCode: result.statusCode),
    };
  }

  void forgot(String key) => succeeded(key);
}

final iptvSourceUpdatesProvider = NotifierProvider<IptvSourceUpdates, Map<String, IptvSourceFailure>>(
  IptvSourceUpdates.new,
);
