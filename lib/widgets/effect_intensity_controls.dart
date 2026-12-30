import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/effect_labels.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/locked_layer_guard.dart';
import 'package:fpaint/widgets/material_free.dart';

/// The dialog of an active effect preview: the effect's icon, name and
/// strength, a slider that drives the live preview, and Cancel and Apply.
/// Pixelate and noise also have a size slider.
class EffectIntensityControls extends StatefulWidget {
  const EffectIntensityControls({
    super.key,
    required this.appProvider,
    required this.l10n,
    required this.sliderKey,
    required this.applyButtonKey,
    required this.cancelButtonKey,
    this.onDismiss,
  });

  final AppProvider appProvider;

  /// Key placed on the Apply button.
  final Key applyButtonKey;

  /// Key placed on the Cancel button.
  final Key cancelButtonKey;

  final AppLocalizations l10n;

  /// Called after Apply or Cancel so the parent can close the dialog.
  final VoidCallback? onDismiss;

  /// Key placed on the intensity [AppSlider].
  final Key sliderKey;

  @override
  State<EffectIntensityControls> createState() => _EffectIntensityControlsState();
}

class _EffectIntensityControlsState extends State<EffectIntensityControls> {
  late double _size;
  late double _strength;
  @override
  void initState() {
    super.initState();
    _strength = widget.appProvider.effectPreviewModel.strength;
    _size = widget.appProvider.effectPreviewModel.size;
  }

  @override
  Widget build(BuildContext context) {
    final SelectionEffect? effect = widget.appProvider.effectPreviewModel.effect;
    if (effect == null) {
      return const SizedBox.shrink();
    }

    return AppDialog(
      title: effectLabel(widget.l10n, effect),
      titleIcon: AppSvgIcon(icon: effect.icon, size: AppLayout.iconSize),
      titleTrailing: AppText(formatFractionPercent(widget.l10n, _strength)),
      onCancel: _cancel,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppSlider(
            key: widget.sliderKey,
            semanticsLabel: widget.l10n.effectIntensity,
            value: _strength,
            min: effect.minStrength,
            max: AppEffects.maxIntensity,
            onChanged: (double value) async {
              setState(() => _strength = value);
              await widget.appProvider.updateEffectPreviewStrength(value);
            },
          ),
          if (effect.supportsSizeControl)
            AppSlider(
              key: Keys.effectSizeDialogSlider,
              label: widget.l10n.effectSize,
              value: _size,
              valueLabel: '${effect.sizeValue(_size)}',
              min: AppEffects.minSize,
              max: AppEffects.maxSize,
              onChanged: (double value) async {
                setState(() => _size = value);
                await widget.appProvider.updateEffectPreviewSize(value);
              },
            ),
        ],
      ),
      actions: <Widget>[
        AppRowSecondaryButton(
          key: widget.cancelButtonKey,
          onPressed: _cancel,
          text: widget.l10n.cancel,
        ),
        AppRowPrimaryButton(
          key: widget.applyButtonKey,
          onPressed: _apply,
          text: widget.l10n.apply,
        ),
      ],
    );
  }

  /// Applies the effect, unless the layer was locked meanwhile, and closes.
  Future<void> _apply() async {
    if (!guardSelectedLayerUnlocked(context, widget.appProvider)) {
      return;
    }
    await widget.appProvider.confirmEffectPreview();
    widget.onDismiss?.call();
  }

  void _cancel() {
    widget.appProvider.cancelEffectPreview();
    widget.onDismiss?.call();
  }
}
