import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/tool_descriptor.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/color_chip_button.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/toolbar_icon_button.dart';

/// The compact layout's always-visible strip over the canvas: the layers, the
/// current tool and its color.
///
/// With the panel tucked away as an overlay, this keeps them one tap away,
/// within reach of a thumb: the layers and the tool each open the panel on
/// their own tab, the swatch opens the color picker. Brush size stays on the canvas edge slider.
class CompactToolStrip extends StatefulWidget {
  /// Creates the strip for [appProvider], opening [shellProvider]'s panel.
  const CompactToolStrip({
    super.key,
    required this.appProvider,
    required this.shellProvider,
  });

  /// Application state holding the tool and its colors.
  final AppProvider appProvider;

  /// Shell state whose panel overlay the tool button opens.
  final ShellProvider shellProvider;

  @override
  State<CompactToolStrip> createState() => _CompactToolStripState();
}

class _CompactToolStripState extends State<CompactToolStrip> {
  /// App state plus tool-option repaints: a tool switch notifies only the
  /// latter, a color change both.
  late Listenable _toolAndColorListenable = _listenableFor(widget.appProvider);
  @override
  void didUpdateWidget(CompactToolStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appProvider != widget.appProvider) {
      _toolAndColorListenable = _listenableFor(widget.appProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _toolAndColorListenable,
      builder: (BuildContext context, Widget? _) {
        final AppLocalizations l10n = context.l10n;
        final AppProvider appProvider = widget.appProvider;
        final ToolDescriptor tool = appProvider.activeTool;
        final InteractionLayoutProfile profile = widget.shellProvider.interactionLayoutProfile;
        final _ToolColor? toolColor = _ToolColor.of(appProvider, l10n);

        return buildToolbarSurface(
          interactionProfile: profile,
          child: Row(
            key: Keys.compactToolStrip,
            mainAxisSize: MainAxisSize.min,
            spacing: profile.toolbarSpacing(profile.buttonSpacing),
            children: <Widget>[
              buildToolbarIconButton(
                key: Keys.compactToolStripLayers,
                tooltip: l10n.sidePanelLayersSection,
                icon: AppIcon.layers,
                interactionProfile: profile,
                onPressed: () => widget.shellProvider.openCompactPanel(CompactPanelSection.layers),
              ),
              buildToolbarIconButton(
                key: Keys.compactToolStripTool,
                tooltip: tool.label(l10n),
                icon: tool.icon,
                interactionProfile: profile,
                onPressed: () => widget.shellProvider.openCompactPanel(CompactPanelSection.tools),
              ),
              if (toolColor != null)
                ColorChipButton(
                  key: Keys.compactToolStripColor,
                  size: profile.toolbarButtonSize,
                  tooltip: toolColor.title,
                  color: toolColor.color,
                  onPressed: () => showColorPicker(
                    context: context,
                    title: toolColor.title,
                    color: toolColor.color,
                    onSelectedColor: toolColor.apply,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  static Listenable _listenableFor(AppProvider appProvider) =>
      Listenable.merge(<Listenable>[appProvider, appProvider.toolOptionsRepaintListenable]);
}

/// The color the active tool paints with, as the panel shows it: the brush
/// color for tools that stroke, else the fill color for tools that fill.
class _ToolColor {
  const _ToolColor({
    required this.title,
    required this.color,
    required this.apply,
  });

  /// The color for [appProvider]'s active tool, or null when it uses none
  /// (selection, smudge, an effect brush).
  static _ToolColor? of(AppProvider appProvider, AppLocalizations l10n) {
    if (appProvider.effectBrushModel.effect != null) {
      return null;
    }
    final ToolKind tool = appProvider.selectedTool;
    if (tool.isSupported(ActionOptions.brushColor)) {
      return _ToolColor(
        title: l10n.brushColor,
        color: appProvider.brushColor,
        apply: (Color color) => appProvider.brushColor = color,
      );
    }
    if (tool.isSupported(ActionOptions.colorFill)) {
      return _ToolColor(
        title: l10n.fillColor,
        color: appProvider.fillColor,
        apply: (Color color) => appProvider.fillColor = color,
      );
    }
    return null;
  }

  /// The color picker's title.
  final String title;

  /// The current color.
  final Color color;

  /// Stores a picked color.
  final ValueChanged<Color> apply;
}
