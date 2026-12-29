import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/app_reveal_switcher.dart';
import 'package:fpaint/widgets/material_free.dart';

/// A tool-options row that folds away: its name and an arrow, with [child]
/// below while it is open. It starts closed.
///
/// An arrow rather than a switch, because nothing is turned on.
class CollapsibleToolOption extends StatefulWidget {
  /// Creates the row, closed.
  const CollapsibleToolOption({
    super.key,
    required this.name,
    required this.compact,
    required this.toggleKey,
    required this.child,
  });

  /// What shows while the row is open.
  final Widget child;

  /// Whether the row is in the narrow rail.
  final bool compact;

  /// What the row holds.
  final String name;

  /// The key of the part that opens and closes the row.
  final Key toggleKey;

  @override
  State<CollapsibleToolOption> createState() => _CollapsibleToolOptionState();
}

class _CollapsibleToolOptionState extends State<CollapsibleToolOption> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final InteractionLayoutProfile profile = InteractionDensity.of(context);
    final Widget arrow = RotatedBox(
      quarterTurns: _isOpen ? AppMath.pair : 0,
      child: AppSvgIcon(icon: AppIcon.arrowDropDown, size: profile.iconSize),
    );
    final bool compact = widget.compact;

    return Container(
      padding: EdgeInsets.all(compact ? 0 : AppSpacing.small),
      decoration: BoxDecoration(
        color: AppColors.panelBackground,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            expanded: _isOpen,
            child: AppButton(
              key: widget.toggleKey,
              hoverScale: AppVisual.full,
              pressedScale: AppVisual.full,
              padding: EdgeInsets.symmetric(horizontal: compact ? 0 : AppSpacing.small),
              constraints: BoxConstraints(minHeight: profile.iconButtonSize),
              onPressed: () => setState(() => _isOpen = !_isOpen),
              child: compact
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        AppText(widget.name, variant: AppTextVariant.label, textAlign: TextAlign.center),
                        arrow,
                      ],
                    )
                  : Row(
                      children: <Widget>[
                        Expanded(child: AppText(widget.name)),
                        arrow,
                      ],
                    ),
            ),
          ),
          AppRevealSwitcher(child: _isOpen ? widget.child : const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// A preview of [CollapsibleToolOption].
@Preview(name: 'CollapsibleToolOption')
Widget collapsibleToolOptionPreview() => const CollapsibleToolOption(
  name: 'Top Colors',
  compact: false,
  toggleKey: Keys.toolPanelTopColorsToggle,
  child: Text('Child'),
);
