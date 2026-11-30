import 'package:flutter/widgets.dart';

/// 枝の画面を、入るたびに作り直す。
///
/// `StatefulShellRoute.indexedStack` の枝は離れても隠れて残る（`Offstage` と `TickerMode(enabled: false)`）。
/// Swift 版ではサイドバーで行き先を変えると画面が作り直されて `@State` が消えるので、下書きを持つ画面は
/// これで包み、隠れていたあとに見えるようになるたびに代（generation）を進めて、新しい状態で始める。
/// どの道（サイドバー・ページの中のリンク・`go`）で離れても同じ。
class FreshOnEntry extends StatefulWidget {
  const FreshOnEntry({super.key, required this.child});

  final Widget child;

  @override
  State<FreshOnEntry> createState() => _FreshOnEntryState();
}

class _FreshOnEntryState extends State<FreshOnEntry> {
  var _generation = 0;
  bool? _active;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (_active == false && active) {
      _generation++;
    }
    _active = active;
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: ValueKey(_generation), child: widget.child);
}
