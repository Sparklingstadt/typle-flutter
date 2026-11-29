import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';

import '../state/providers.dart';

enum SaveState { idle, saving, saved, failed }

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
  });

  bool get started => session.startedAt != null;
  bool get finished => session.finishedAt != null;
  bool get running => started && !finished;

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
  }) => PracticeState(
    listId: listId ?? this.listId,
    session: session ?? this.session,
    device: device ?? this.device,
    record: record ?? this.record,
    saveState: saveState ?? this.saveState,
    saveError: clearSaveError ? null : (saveError ?? this.saveError),
    wordCount: wordCount,
    composing: composing ?? this.composing,
    restartCount: restartCount,
  );
}

final practiceProvider = NotifierProvider<PracticeController, PracticeState>(
  PracticeController.new,
);

/// 他の画面（一覧・ランキング）から「このリストを練習する」と頼む箱（Swift 版の `AppModel.practice(listId:)`）。
/// 練習の画面が受け取って、練習中なら確認を挟んでから切り替え、受け取ったら空に戻す。
final practiceRequestProvider = NotifierProvider<PracticeRequest, String?>(
  PracticeRequest.new,
);

class PracticeRequest extends Notifier<String?> {
  @override
  String? build() => null;

  void request(String listId) => state = listId;

  void clear() => state = null;
}

class PracticeController extends Notifier<PracticeState> {
  @override
  PracticeState build() => const PracticeState();

  /// 練習するリストを選んで、最初からやり直す。
  void select(String? listId) => _reset(listId: listId);

  /// 同じリストで最初からやり直す。
  void restart() => _reset(listId: state.listId);

  void _reset({required String? listId}) {
    state = PracticeState(listId: listId, restartCount: state.restartCount + 1);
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
    final next = typeInput(state.session, list.words, value, now);
    final starting = state.session.startedAt == null && next.startedAt != null;
    final device = starting ? ref.read(chosenDeviceProvider) : state.device;
    state = PracticeState(
      listId: list.id,
      session: next,
      device: device,
      saveState: state.saveState,
      wordCount: list.words.length,
      composing: state.composing,
      restartCount: state.restartCount,
    );
    if (next.finishedAt != null) {
      StoredRecord record;
      try {
        record = makeRecord(
          next,
          wordCount: list.words.length,
          id: randomId(),
          device: device,
        );
      } on TypleError {
        return next.input;
      }
      state = state.copyWith(record: record);
      _save(record, list.id);
    }
    return next.input;
  }

  Future<void> retrySave() {
    final record = state.record;
    final listId = state.listId;
    if (record == null || listId == null) {
      return Future.value();
    }
    return _save(record, listId);
  }

  Future<void> _save(StoredRecord record, String listId) async {
    state = state.copyWith(saveState: SaveState.saving, clearSaveError: true);
    try {
      await ref
          .read(workspaceProvider.notifier)
          .addRecord(record, listId: listId);
      if (ref.mounted && state.record == record) {
        state = state.copyWith(saveState: SaveState.saved);
      }
    } on TypleError catch (e) {
      if (ref.mounted && state.record == record) {
        state = state.copyWith(saveState: SaveState.failed, saveError: e);
      }
    } on Object {
      if (ref.mounted && state.record == record) {
        state = state.copyWith(
          saveState: SaveState.failed,
          saveError: const TypleError('localWriteFailed'),
        );
      }
    }
  }
}
