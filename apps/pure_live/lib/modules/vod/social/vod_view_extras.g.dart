// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_view_extras.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The station's own summary of an archive — its AI 视频总结: a paragraph and
/// an outline whose points name a moment. The endpoint takes a signed-in
/// viewer only, and answers nothing for most archives (it is made for the
/// long, talked-through ones); every one of those answers is null here, so
/// the card simply does not stand. A refusal is silence too: the card is
/// the station's courtesy, never a floor's failure.

@ProviderFor(vodSummary)
final vodSummaryProvider = VodSummaryFamily._();

/// The station's own summary of an archive — its AI 视频总结: a paragraph and
/// an outline whose points name a moment. The endpoint takes a signed-in
/// viewer only, and answers nothing for most archives (it is made for the
/// long, talked-through ones); every one of those answers is null here, so
/// the card simply does not stand. A refusal is silence too: the card is
/// the station's courtesy, never a floor's failure.

final class VodSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<VodSummary?>,
          VodSummary?,
          FutureOr<VodSummary?>
        >
    with $FutureModifier<VodSummary?>, $FutureProvider<VodSummary?> {
  /// The station's own summary of an archive — its AI 视频总结: a paragraph and
  /// an outline whose points name a moment. The endpoint takes a signed-in
  /// viewer only, and answers nothing for most archives (it is made for the
  /// long, talked-through ones); every one of those answers is null here, so
  /// the card simply does not stand. A refusal is silence too: the card is
  /// the station's courtesy, never a floor's failure.
  VodSummaryProvider._({
    required VodSummaryFamily super.from,
    required (int, int, int) super.argument,
  }) : super(
         retry: null,
         name: r'vodSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodSummaryHash();

  @override
  String toString() {
    return r'vodSummaryProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<VodSummary?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<VodSummary?> create(Ref ref) {
    final argument = this.argument as (int, int, int);
    return vodSummary(ref, argument.$1, argument.$2, argument.$3);
  }

  @override
  bool operator ==(Object other) {
    return other is VodSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodSummaryHash() => r'6444e52e7ff3af7588ef8ffa4bc9b0ff915aca3a';

/// The station's own summary of an archive — its AI 视频总结: a paragraph and
/// an outline whose points name a moment. The endpoint takes a signed-in
/// viewer only, and answers nothing for most archives (it is made for the
/// long, talked-through ones); every one of those answers is null here, so
/// the card simply does not stand. A refusal is silence too: the card is
/// the station's courtesy, never a floor's failure.

final class VodSummaryFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<VodSummary?>, (int, int, int)> {
  VodSummaryFamily._()
    : super(
        retry: null,
        name: r'vodSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The station's own summary of an archive — its AI 视频总结: a paragraph and
  /// an outline whose points name a moment. The endpoint takes a signed-in
  /// viewer only, and answers nothing for most archives (it is made for the
  /// long, talked-through ones); every one of those answers is null here, so
  /// the card simply does not stand. A refusal is silence too: the card is
  /// the station's courtesy, never a floor's failure.

  VodSummaryProvider call(int aid, int cid, int upMid) =>
      VodSummaryProvider._(argument: (aid, cid, upMid), from: this);

  @override
  String toString() => r'vodSummaryProvider';
}

/// How many people the station says are watching the archive right now —
/// its own words (`10万+`), which is why the answer is a string. Silence on
/// any refusal: the figure is a courtesy line in the details.

@ProviderFor(vodOnlineCount)
final vodOnlineCountProvider = VodOnlineCountFamily._();

/// How many people the station says are watching the archive right now —
/// its own words (`10万+`), which is why the answer is a string. Silence on
/// any refusal: the figure is a courtesy line in the details.

final class VodOnlineCountProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// How many people the station says are watching the archive right now —
  /// its own words (`10万+`), which is why the answer is a string. Silence on
  /// any refusal: the figure is a courtesy line in the details.
  VodOnlineCountProvider._({
    required VodOnlineCountFamily super.from,
    required (int, int, String) super.argument,
  }) : super(
         retry: null,
         name: r'vodOnlineCountProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodOnlineCountHash();

  @override
  String toString() {
    return r'vodOnlineCountProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    final argument = this.argument as (int, int, String);
    return vodOnlineCount(ref, argument.$1, argument.$2, argument.$3);
  }

  @override
  bool operator ==(Object other) {
    return other is VodOnlineCountProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodOnlineCountHash() => r'6fa20b3bfeadadb522b5e5ea69f6ef7429b33688';

/// How many people the station says are watching the archive right now —
/// its own words (`10万+`), which is why the answer is a string. Silence on
/// any refusal: the figure is a courtesy line in the details.

final class VodOnlineCountFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<String?>, (int, int, String)> {
  VodOnlineCountFamily._()
    : super(
        retry: null,
        name: r'vodOnlineCountProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// How many people the station says are watching the archive right now —
  /// its own words (`10万+`), which is why the answer is a string. Silence on
  /// any refusal: the figure is a courtesy line in the details.

  VodOnlineCountProvider call(int aid, int cid, String bvid) =>
      VodOnlineCountProvider._(argument: (aid, cid, bvid), from: this);

  @override
  String toString() => r'vodOnlineCountProvider';
}

/// The id the station files a cinema episode's comments under. Its document
/// names no oid for a PGC episode: the episode's own id is asked first — the
/// web reader's own answer — and the archive's id stands where that one is
/// refused. Null where both are: the episode has no comments door, and the
/// season page shows no comments tab for it.

@ProviderFor(vodSeasonCommentOid)
final vodSeasonCommentOidProvider = VodSeasonCommentOidFamily._();

/// The id the station files a cinema episode's comments under. Its document
/// names no oid for a PGC episode: the episode's own id is asked first — the
/// web reader's own answer — and the archive's id stands where that one is
/// refused. Null where both are: the episode has no comments door, and the
/// season page shows no comments tab for it.

final class VodSeasonCommentOidProvider
    extends $FunctionalProvider<AsyncValue<int?>, int?, FutureOr<int?>>
    with $FutureModifier<int?>, $FutureProvider<int?> {
  /// The id the station files a cinema episode's comments under. Its document
  /// names no oid for a PGC episode: the episode's own id is asked first — the
  /// web reader's own answer — and the archive's id stands where that one is
  /// refused. Null where both are: the episode has no comments door, and the
  /// season page shows no comments tab for it.
  VodSeasonCommentOidProvider._({
    required VodSeasonCommentOidFamily super.from,
    required (int, int) super.argument,
  }) : super(
         retry: null,
         name: r'vodSeasonCommentOidProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodSeasonCommentOidHash();

  @override
  String toString() {
    return r'vodSeasonCommentOidProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int?> create(Ref ref) {
    final argument = this.argument as (int, int);
    return vodSeasonCommentOid(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is VodSeasonCommentOidProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodSeasonCommentOidHash() =>
    r'33e74c5b0bbe4e4eb364bdfd8a69e00bf380aff3';

/// The id the station files a cinema episode's comments under. Its document
/// names no oid for a PGC episode: the episode's own id is asked first — the
/// web reader's own answer — and the archive's id stands where that one is
/// refused. Null where both are: the episode has no comments door, and the
/// season page shows no comments tab for it.

final class VodSeasonCommentOidFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<int?>, (int, int)> {
  VodSeasonCommentOidFamily._()
    : super(
        retry: null,
        name: r'vodSeasonCommentOidProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The id the station files a cinema episode's comments under. Its document
  /// names no oid for a PGC episode: the episode's own id is asked first — the
  /// web reader's own answer — and the archive's id stands where that one is
  /// refused. Null where both are: the episode has no comments door, and the
  /// season page shows no comments tab for it.

  VodSeasonCommentOidProvider call(int episodeId, int aid) =>
      VodSeasonCommentOidProvider._(argument: (episodeId, aid), from: this);

  @override
  String toString() => r'vodSeasonCommentOidProvider';
}
