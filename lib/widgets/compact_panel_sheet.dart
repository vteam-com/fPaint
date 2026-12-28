import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// A sheet over the bottom of the canvas that holds the compact layout's panel.
///
/// It opens at half height. Its handle and [header] drag it up to nearly full
/// height, back down, or closed.
class CompactPanelSheet extends StatefulWidget {
  /// Creates a sheet showing [child] below [header].
  const CompactPanelSheet({
    super.key,
    required this.header,
    required this.onDismiss,
    required this.child,
  });

  /// The content, which scrolls by itself.
  final Widget child;

  /// The row under the grab handle, which drags the sheet too.
  final Widget header;

  /// Called when the user drags the sheet closed.
  final VoidCallback onDismiss;

  @override
  State<CompactPanelSheet> createState() => _CompactPanelSheetState();
}

class _CompactPanelSheetState extends State<CompactPanelSheet> {
  double _heightFactor = AppLayout.compactSheetHalfFactor;
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isAnimated = !_isDragging && !MediaQuery.disableAnimationsOf(context);

        return Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedContainer(
            key: Keys.compactPanelOverlay,
            duration: isAnimated ? AppDefaults.compactSheetAnimationDuration : Duration.zero,
            curve: Curves.easeOut,
            height: constraints.maxHeight * _heightFactor,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: AppColors.shellChromeBackground,
              borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: <Widget>[
                  _buildDragArea(constraints.maxHeight),
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// The handle and header, which drag the sheet over [availableHeight].
  Widget _buildDragArea(double availableHeight) {
    return GestureDetector(
      key: Keys.compactPanelHandle,
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (DragStartDetails _) => setState(() => _isDragging = true),
      onVerticalDragUpdate: (DragUpdateDetails details) => setState(() {
        _heightFactor = (_heightFactor - details.delta.dy / availableHeight).clamp(
          AppLayout.compactSheetMinFactor,
          AppLayout.compactSheetFullFactor,
        );
      }),
      onVerticalDragEnd: (DragEndDetails _) => _settle(),
      onVerticalDragCancel: _settle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.medium),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.textSecondary,
                borderRadius: BorderRadius.all(Radius.circular(AppLayout.compactSheetHandleHeight)),
              ),
              child: SizedBox(
                width: AppLayout.compactSheetHandleWidth,
                height: AppLayout.compactSheetHandleHeight,
              ),
            ),
          ),
          widget.header,
        ],
      ),
    );
  }

  /// Rests the released sheet at the nearer of its two heights, or closes it
  /// when it was let go low.
  void _settle() {
    if (_heightFactor < AppLayout.compactSheetDismissFactor) {
      widget.onDismiss();
      return;
    }
    const double midpoint = (AppLayout.compactSheetHalfFactor + AppLayout.compactSheetFullFactor) / AppMath.pair;
    setState(() {
      _isDragging = false;
      _heightFactor = _heightFactor < midpoint ? AppLayout.compactSheetHalfFactor : AppLayout.compactSheetFullFactor;
    });
  }
}
