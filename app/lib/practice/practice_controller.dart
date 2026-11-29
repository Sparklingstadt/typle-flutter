import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';

import '../state/providers.dart';

/// 端末の選び（Handwriting・思い出して打つ）で [list] を練習するときのモード（Swift 版の
/// `WritingChoice.mode(for:)`）：印があって Handwriting を選んでいれば writing、そうでなければ選んだとおり
/// recall か normal。
PracticeMode choiceMode(
  WordList? list, {
  required bool writing,
  required bool recall,
}) => currentMode(
  writing: practiceMode(list, writing: writing) == PracticeMode.writing,
  started: false,
  chosen: recall ? PracticeMode.recall : PracticeMode.normal,
);

enum SaveState { idle, saving, saved, failed }

/// 復習で練習するもの（Web 版 usePractice.ts の ReviewKind）：終えたばかりの回で間違えた単語か、ホームから選んだ
/// リストの苦手な単語。復習は記録しない。
enum ReviewKind { missed, weak }

/// 手書きの判定のあとに見せる、読み取れた文字（Swift 版の `WritingFeedback`）。
sealed class WritingFeedback {
  const WritingFeedback();
}

/// 読み取れたが合わなかった文字。
class WritingRead extends WritingFeedback {
  final String text;

  const WritingRead(this.text);

  @override
  bool operator ==(Object other) => other is WritingRead && other.text == text;

  @override
  int get hashCode => Object.hash(WritingRead, text);
}

/// 何も読み取れなかった。
class WritingUnreadable extends WritingFeedback {
  const WritingUnreadable();

  @override
  bool operator ==(Object other) => other is WritingUnreadable;

  @override
  int get hashCode => (WritingUnreadable).hashCode;
}

/// 練習 1 回分の状態（Swift 版の `PracticeModel`）。
class PracticeState {
  /// 練習しているリスト。null なら先頭のリスト（画面が決める）。
  final String? listId;
  final TypingSession session;

  /// 練習を始めたときに選んでいた端末。途中で選び直しても記録の端末は変わらない。
  final PracticeDevice? device;
  final StoredRecord? record;
  final SaveState saveState;
  final TypleError? saveError;

  /// 練習を始めたときのリストの単語数。リストの編集で数が変わったら、続きの位置が合わないので最初からにする。
  final int? wordCount;

  /// 入力方式が変換中か。
  final bool composing;

  /// やり直した回数。単語を区別する鍵に使う。
  final int restartCount;

  /// 練習のしかた：手書きなら `writing`、思い出して打つなら `recall`。
  final PracticeMode mode;

  /// 手書きで読み取る言語。
  final WritingLanguage language;

  /// 最後の判定で読み取れた文字。次の語に進む・やり直す・飛ばすと消える。
  final WritingFeedback? writingFeedback;

  /// 復習なら、何の復習か。復習はリストの `reviewWords` だけを練習し、記録しない・ベストとも比べない。
  final ReviewKind? review;

  /// 復習で練習する語。復習でなければ null。
  final List<Word>? reviewWords;

  /// 終えた苦手な単語の復習で、リストに残す `weakReview`。保存し直すときに使う。
  final WeakReview? weakReview;

  const PracticeState({
    this.listId,
    this.session = const TypingSession(),
    this.device,
    this.record,
    this.saveState = SaveState.idle,
    this.saveError,
    this.wordCount,
    this.composing = false,
    this.restartCount = 0,
    this.mode = PracticeMode.normal,
    this.language = WritingLanguage.en,
    this.writingFeedback,
    this.review,
    this.reviewWords,
    this.weakReview,
  });

  bool get started => session.startedAt != null;
  bool get finished => session.finishedAt != null;
  bool get running => started && !finished;

  /// 練習しているリスト：復習のあいだは、復習する語だけにしたもの（Swift 版の `PracticeModel.list(in:)`）。
  WordList practised(WordList list) {
    final words = reviewWords;
    return words != null && list.id == listId
        ? list.copyWith(words: words)
        : list;
  }

  /// 空の欄に戻す項目は個別に作り直すので、渡した項目だけ変える。
  PracticeState copyWith({
    TypingSession? session,
    String? listId,
    PracticeDevice? device,
    StoredRecord? record,
    SaveState? saveState,
    TypleError? saveError,
    bool clearSaveError = false,
    bool? composing,
    int? wordCount,
    WritingFeedback? writingFeedback,
    bool clearWritingFeedback = false,
    WeakReview? weakReview,
  }) => PracticeState(
    listId: listId ?? this.listId,
    session: session ?? this.session,
    device: device ?? this.device,
    record: record ?? this.record,
    saveState: saveState ?? this.saveState,
    saveError: clearSaveError ? null : (saveError ?? this.saveError),
    wordCount: wordCount ?? this.wordCount,
    composing: composing ?? this.composing,
    restartCount: restartCount,
    mode: mode,
    language: language,
    writingFeedback: clearWritingFeedback
        ? null
        : (writingFeedback ?? this.writingFeedback),
    review: review,
    reviewWords: reviewWords,
    weakReview: weakReview ?? this.weakReview,
  );
}

final practiceProvider = NotifierProvider<PracticeController, PracticeState>(
  PracticeController.new,
);

/// 他の画面から頼む練習：リストと、復習なら何の復習か（Web 版の `/play?list=<id>&review=weak`）。
typedef PracticeAsk = ({String listId, ReviewKind? review});

/// 他の画面（ホーム・一覧・ランキング）から「このリストを練習する」と頼む箱（Swift 版の `AppModel.practice(listId:review:)`）。
/// 練習の画面が受け取って、練習中なら確認を挟んでから切り替え、受け取ったら空に戻す。
final practiceRequestProvider = NotifierProvider<PracticeRequest, PracticeAsk?>(
  PracticeRequest.new,
);

class PracticeRequest extends Notifier<PracticeAsk?> {
  @override
  PracticeAsk? build() => null;

  /// [review] が `ReviewKind.weak` なら、そのリストの苦手な単語だけを記録なしで練習する。
  void request(String listId, {ReviewKind? review}) =>
      state = (listId: listId, review: review);

  void clear() => state = null;
}

class PracticeController extends Notifier<PracticeState> {
  @override
  PracticeState build() => const PracticeState();

  /// 練習するリストを選んで、最初からやり直す。[mode]・[language] が null なら今のまま（Swift 版の
  /// `PracticeModel.restart(listId:mode:language:)` と同じ）。
  void select(
    String? listId, {
    PracticeMode? mode,
    WritingLanguage? language,
  }) => _reset(listId: listId, mode: mode, language: language);

  /// 同じリストで最初からやり直す。復習のあとはリスト全体に戻る。[mode]・[language] が null なら今のまま。
  void restart({PracticeMode? mode, WritingLanguage? language}) =>
      _reset(listId: state.listId, mode: mode, language: language);

  /// 同じリストの `words` だけを、同じやり方（打つ・思い出して打つ・書く）で練習し直す。記録しない。語がなければ
  /// リスト全体の練習になる（Swift 版の `PracticeModel.restart(review:)`）。
  void startReview(
    ReviewKind kind,
    List<Word> words, {
    String? listId,
    PracticeMode? mode,
    WritingLanguage? language,
  }) => _reset(
    listId: listId ?? state.listId,
    mode: mode,
    language: language,
    review: words.isEmpty ? null : (kind: kind, words: words),
  );

  void _reset({
    required String? listId,
    required PracticeMode? mode,
    required WritingLanguage? language,
    ({ReviewKind kind, List<Word> words})? review,
  }) {
    state = PracticeState(
      listId: listId,
      restartCount: state.restartCount + 1,
      mode: mode ?? state.mode,
      language: language ?? state.language,
      review: review?.kind,
      reviewWords: review == null ? null : List.unmodifiable(review.words),
    );
  }

  void setComposing(bool value) {
    if (state.composing != value) {
      state = state.copyWith(composing: value);
    }
  }

  /// 欄の確定した入力を判定して、判定済みの入力を返す。最後の単語で終わったら記録を作って保存する。
  String enter(String value, {required WordList list, required double now}) {
    if (state.record != null) {
      return state.session.input;
    }
    final next = typeInput(
      state.session,
      list.words,
      value,
      now,
      options: ref.read(typingOptionsProvider),
    );
    _apply(next, list);
    return next.input;
  }

  /// 思い出して打つで、今の単語の残りを見せる。残りの文字を試行とミスに 1 回だけ数え、打つ前なら時計を動かす
  /// （Swift 版の `PracticeModel.reveal`）。
  void reveal({required WordList list, required double now}) {
    if (state.record != null || state.finished) {
      return;
    }
    _applySession(revealAnswer(state.session, list.words, now));
  }

  // 手書き（Swift 版の `PracticeModel` の Handwriting）。

  bool get _writingActive =>
      state.mode == PracticeMode.writing &&
      state.record == null &&
      !state.finished;

  /// 最初のストロークで時計を動かす。
  void beginWriting({required double now}) {
    if (!_writingActive) {
      return;
    }
    _applySession(startWriting(state.session, now: now));
  }

  /// 書いたものを判定する。黙った読み取り（explicit: false）は、合ったときだけ次へ進む。
  void judgeWritten(
    List<String> candidates, {
    required WordList list,
    required bool explicit,
    required double now,
  }) {
    if (!_writingActive) {
      return;
    }
    final index = state.session.index;
    final before = state.session;
    var next = judgeWriting(
      before,
      words: list.words,
      candidates: candidates,
      now: now,
      language: state.language,
      options: ref.read(typingOptionsProvider),
      explicit: explicit,
    );
    // 止めていた回を、書き終えた時刻の黙った読み取りで進めても、止まっていた時間は数えない。
    final pausedAt = before.pausedAt;
    if (!explicit && pausedAt != null && next.pausedAt == null) {
      next = pauseSession(next, pausedAt);
    }
    WritingFeedback? feedback;
    var clear = false;
    if (next.index != index || next.finishedAt != null) {
      clear = true;
    } else if (explicit) {
      feedback = const WritingUnreadable();
      for (final c in candidates) {
        if (normalizeWriting(c, language: state.language).isNotEmpty) {
          feedback = WritingRead(c);
          break;
        }
      }
    }
    _apply(next, list, feedback: feedback, clearFeedback: clear);
  }

  /// 今の語を飛ばす（ミスに数える）。
  void skip({required WordList list, required double now}) {
    if (!_writingActive) {
      return;
    }
    _apply(
      skipWord(state.session, words: list.words, now: now),
      list,
      clearFeedback: true,
    );
  }

  /// アプリが背景に行ったとき・欄の焦点が外れたときに時計を止める。
  void pause({required double now}) {
    if (state.mode != PracticeMode.writing) {
      return;
    }
    _applySession(pauseSession(state.session, now));
  }

  void _applySession(TypingSession next) {
    final starting = state.session.startedAt == null && next.startedAt != null;
    state = state.copyWith(
      session: next,
      device: starting ? ref.read(chosenDeviceProvider) : state.device,
    );
  }

  /// 判定した session を状態に入れ、終わっていれば記録を作って保存する（打つ・書くで共通）。
  void _apply(
    TypingSession next,
    WordList list, {
    WritingFeedback? feedback,
    bool clearFeedback = false,
  }) {
    final wasFinished = state.finished;
    final starting = state.session.startedAt == null && next.startedAt != null;
    final device = starting ? ref.read(chosenDeviceProvider) : state.device;
    state = state.copyWith(
      listId: list.id,
      session: next,
      device: device,
      wordCount: list.words.length,
      writingFeedback: feedback,
      clearWritingFeedback: clearFeedback,
    );
    // 終えた回にもう一度入力が来ても、保存し直さない（Swift 版の `wasFinished`）。
    if (next.finishedAt == null || wasFinished) {
      return;
    }
    // 復習は記録しない（ベストとも比べない）。
    if (state.review != null) {
      _finishReview(next, list);
      return;
    }
    StoredRecord record;
    try {
      record = makeRecord(
        next,
        words: list.words,
        id: randomId(),
        device: device,
        // 始めた回は始めたときのモードのまま。途中で思い出して打つを選び直しても、記録のモードは変わらない。
        mode: currentMode(
          writing: state.mode == PracticeMode.writing,
          started: true,
          runMode: state.mode,
          chosen: ref.read(settingsProvider).recall
              ? PracticeMode.recall
              : PracticeMode.normal,
        ),
      );
    } on TypleError {
      return;
    }
    state = state.copyWith(record: record);
    _save(record, list.id);
  }

  /// 終えた復習の後始末。間違えた単語の復習は何も残さない。苦手な単語の復習（打つ・思い出して打つ）は、リストに
  /// `weakReview` を保存し、そこで正しく打てた語を苦手でなくする（Swift 版の `PracticeModel.saveWeakReview`）。
  /// Handwriting の回は苦手な単語に数えないので残さない。[list] は復習する語だけにしたリスト。
  void _finishReview(TypingSession finished, WordList list) {
    if (state.review != ReviewKind.weak || state.mode == PracticeMode.writing) {
      return;
    }
    WeakReview review;
    try {
      review = weakReviewOf(finished, words: list.words);
    } on TypleError {
      return;
    }
    state = state.copyWith(weakReview: review);
    _saveWeakReview(review, list.id);
  }

  /// 保存に失敗した記録（苦手な単語の復習なら `weakReview`）を保存し直す。
  Future<void> retrySave() {
    final listId = state.listId;
    if (listId == null) {
      return Future.value();
    }
    if (state.weakReview case final review?) {
      return _saveWeakReview(review, listId);
    }
    if (state.record case final record?) {
      return _save(record, listId);
    }
    return Future.value();
  }

  Future<void> _save(StoredRecord record, String listId) => _persist(
    () =>
        ref.read(workspaceProvider.notifier).addRecord(record, listId: listId),
  );

  Future<void> _saveWeakReview(WeakReview review, String listId) => _persist(
    () => ref
        .read(workspaceProvider.notifier)
        .saveWeakReview(review, listId: listId),
  );

  /// 保存して、その結果を `saveState` に出す。待つあいだにやり直した回には出さない。
  Future<void> _persist(Future<void> Function() save) async {
    final run = state.restartCount;
    state = state.copyWith(saveState: SaveState.saving, clearSaveError: true);
    bool current() => ref.mounted && state.restartCount == run;
    try {
      await save();
      if (current()) {
        state = state.copyWith(saveState: SaveState.saved);
      }
    } on TypleError catch (e) {
      if (current()) {
        state = state.copyWith(saveState: SaveState.failed, saveError: e);
      }
    } on Object {
      if (current()) {
        state = state.copyWith(
          saveState: SaveState.failed,
          saveError: const TypleError('localWriteFailed'),
        );
      }
    }
  }
}
