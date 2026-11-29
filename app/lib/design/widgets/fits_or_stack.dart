import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// [leading] を左、[trailing] を右に 1 行で並べ、収まらなければ [trailing] を [leading] の下（右寄せ）に回す。
/// Swift 版の `ViewThatFits(in: .horizontal) { HStack { leading; Spacer; trailing }; VStack { … } }` と同じく、
/// 決まった幅でなく、子のふだんの幅（折り返さない幅）が収まるかどうかで選ぶ。
///
/// 縦に並べるとき、[trailing] は幅の上限を受けて（`Wrap` なら）折り返す。
class FitsOrStack extends MultiChildRenderObjectWidget {
  FitsOrStack({
    super.key,
    Widget? leading,
    required Widget trailing,
    this.spacing = 16,
    this.runSpacing = 8,
  }) : hasLeading = leading != null,
       super(children: [?leading, trailing]);

  final bool hasLeading;

  /// 横に並べるときの、あいだの最小の幅。
  final double spacing;

  /// 縦に並べるときの、あいだの高さ。
  final double runSpacing;

  @override
  RenderFitsOrStack createRenderObject(BuildContext context) =>
      RenderFitsOrStack(hasLeading, spacing, runSpacing);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderFitsOrStack renderObject,
  ) {
    renderObject
      ..hasLeading = hasLeading
      ..spacing = spacing
      ..runSpacing = runSpacing;
  }
}

class _ParentData extends ContainerBoxParentData<RenderBox> {}

class RenderFitsOrStack extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ParentData> {
  RenderFitsOrStack(this._hasLeading, this._spacing, this._runSpacing);

  bool _hasLeading;
  set hasLeading(bool value) {
    if (value != _hasLeading) {
      _hasLeading = value;
      markNeedsLayout();
    }
  }

  double _spacing;
  set spacing(double value) {
    if (value != _spacing) {
      _spacing = value;
      markNeedsLayout();
    }
  }

  double _runSpacing;
  set runSpacing(double value) {
    if (value != _runSpacing) {
      _runSpacing = value;
      markNeedsLayout();
    }
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ParentData) {
      child.parentData = _ParentData();
    }
  }

  RenderBox? get _leading => _hasLeading ? firstChild : null;
  RenderBox get _trailing => lastChild!;

  @override
  void performLayout() {
    final maxWidth = constraints.maxWidth;
    final leading = _leading;
    final trailing = _trailing;
    // ふだんの幅（折り返さない幅）を測る。
    const natural = BoxConstraints();
    leading?.layout(natural, parentUsesSize: true);
    trailing.layout(natural, parentUsesSize: true);
    final leadingWidth = leading?.size.width ?? 0;
    final gap = leading == null ? 0.0 : _spacing;
    final horizontal = leadingWidth + gap + trailing.size.width <= maxWidth;
    if (horizontal) {
      final height = math.max(leading?.size.height ?? 0, trailing.size.height);
      final width = maxWidth.isFinite
          ? maxWidth
          : leadingWidth + gap + trailing.size.width;
      if (leading != null) {
        (leading.parentData! as _ParentData).offset = Offset(
          0,
          (height - leading.size.height) / 2,
        );
      }
      (trailing.parentData! as _ParentData).offset = Offset(
        width - trailing.size.width,
        (height - trailing.size.height) / 2,
      );
      size = constraints.constrain(Size(width, height));
      return;
    }
    final bounded = BoxConstraints(maxWidth: maxWidth);
    leading?.layout(bounded, parentUsesSize: true);
    trailing.layout(bounded, parentUsesSize: true);
    var y = 0.0;
    if (leading != null) {
      (leading.parentData! as _ParentData).offset = Offset.zero;
      y = leading.size.height + _runSpacing;
    }
    (trailing.parentData! as _ParentData).offset = Offset(
      maxWidth - trailing.size.width,
      y,
    );
    size = constraints.constrain(Size(maxWidth, y + trailing.size.height));
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    var width = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      width = math.max(width, child.getMinIntrinsicWidth(height));
    }
    return width;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    var width = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      width += child.getMaxIntrinsicWidth(height);
    }
    return width + (_hasLeading ? _spacing : 0);
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
