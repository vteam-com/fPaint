import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/blend_mode.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/color_preview.dart';
import 'package:fpaint/widgets/container_slider.dart';
import 'package:fpaint/widgets/layer_actions.dart';
import 'package:fpaint/widgets/layer_thumbnail.dart';
import 'package:fpaint/widgets/locked_layer_guard.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/name_dialog.dart';
import 'package:fpaint/widgets/truncated_text.dart';

/// A widget that displays a layer in the layer selector panel.
class LayerSelector extends StatelessWidget {
  const LayerSelector({
    super.key,
    required this.context,
    required this.layers,
    required this.layer,
    required this.minimal,
    required this.isSelected,
    required this.allowRemoveLayer,
  });

  /// Whether to allow removing the layer.
  final bool allowRemoveLayer;

  /// The build context.
  final BuildContext context;

  /// Whether the layer is selected.
  final bool isSelected;

  /// The layer to display.
  final LayerProvider layer;

  /// The document this layer belongs to. Passed in by the parent (which already
  /// holds it) rather than resolved from context, so the selector still works
  /// when built outside the editor's [InheritedControllerScope] (e.g. in an
  /// overlay/dialog subtree rooted above that scope).
  final LayersProvider layers;

  /// Whether to display the layer in minimal mode.
  final bool minimal;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(
        minimal ? AppSpacing.thin : AppSpacing.small,
      ).copyWith(left: layer.isClippedToBelow && !minimal ? AppSpacing.large : null),
      padding: EdgeInsets.all(minimal ? AppSpacing.thin : AppSpacing.small),
      decoration: BoxDecoration(
        color: layer.isVisible ? null : AppColors.layerHiddenBackground,
        border: Border.all(
          color: layer.isSelected ? AppColors.selected : AppColors.grey700,
          width: AppStroke.emphasis,
        ),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: minimal
          ? _buildForSmallSurface(
              layer,
            )
          : _buildForLargeSurface(
              context,
              layers,
              layer,
              allowRemoveLayer,
            ),
    );
  }

  /// Returns information about the layer.
  String information() {
    final AppLocalizations l10n = context.l10n;
    final List<String> texts = <String>[
      '[${layer.id}]',
      layer.name,
      if (!layer.isVisible) l10n.layerHidden,
      if (layer.isLocked) l10n.layerEditsLocked,
      if (layer.preserveAlpha) l10n.layerTransparencyLocked,
      if (layer.isClippedToBelow) l10n.layerClippedToBelow,
      '${l10n.layerOpacity}${layer.opacity.toStringAsFixed(0)}',
      '${l10n.layerBlend}${blendModeToText(layer.blendMode, l10n)}',
    ];
    return texts.join('\n');
  }

  /// Renames the layer.
  Future<void> renameLayer() async {
    final String? newName = await showNameDialog(
      context: context,
      title: context.l10n.layerNameTitle,
      initialName: layer.name,
    );

    if (newName == null) {
      return;
    }
    layer.name = newName;
    layers.update();
  }

  /// Builds the inline button for [action], labelled with [tooltip] (the
  /// action's menu label by default) and tinted [defaultColor] when the action
  /// has no state tint.
  Widget _buildActionButton(
    LayerAction action,
    LayersProvider layers, {
    Key? key,
    String? tooltip,
    Color? defaultColor,
  }) {
    return Builder(
      builder: (BuildContext buttonContext) => AppButtonIcon(
        key: key,
        tooltip: tooltip ?? action.label(buttonContext.l10n, layer),
        // Holding the row picks it up to reorder it.
        showsTooltipOnLongPress: false,
        icon: action.icon(layer),
        color: action.iconColor(layer) ?? defaultColor,
        onPressed: () => _performAction(action, layers, menuAnchor: buttonContext),
      ),
    );
  }

  /// Builds the layer selector for a large surface.
  Widget _buildForLargeSurface(
    BuildContext context,
    LayersProvider layers,
    LayerProvider layer,
    bool allowRemoveLayer,
  ) {
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final bool hasBoundedWidth = constraints.hasBoundedWidth;
        return Row(
          mainAxisSize: hasBoundedWidth ? MainAxisSize.max : MainAxisSize.min,
          children: <Widget>[
            _flexibleForWidth(
              hasBoundedWidth: hasBoundedWidth,
              child: Column(
                mainAxisSize: hasBoundedWidth ? MainAxisSize.max : MainAxisSize.min,
                children: <Widget>[
                  _buildLayerName(layers),
                  if (isSelected) _buildLayerControls(context, layers, layer, allowRemoveLayer),
                ],
              ),
            ),
            _buildThumbnailPreviewAndVisibility(
              layers,
              layer,
            ),
          ],
        );
      },
    );
  }

  /// Builds the layer selector for a small surface.
  Widget _buildForSmallSurface(
    LayerProvider layer,
  ) {
    return AppTooltip(
      message: information(),
      child: Column(
        children: <Widget>[
          TruncatedTextWidget(text: layer.name, maxLength: AppSpacing.medium.toInt()),
          _buildThumbnailPreviewAndVisibility(
            layers,
            layer,
          ),
        ],
      ),
    );
  }

  /// Builds the layer controls widget.
  Widget _buildLayerControls(
    BuildContext context,
    LayersProvider layers,
    LayerProvider layer,
    bool allowRemoveLayer,
  ) {
    final AppLocalizations l10n = context.l10n;
    return Wrap(
      alignment: WrapAlignment.center,
      children: <Widget>[
        _buildActionButton(LayerAction.addAbove, layers, key: Keys.layerAddAboveButton),
        if (allowRemoveLayer) ...<Widget>[
          _buildActionButton(LayerAction.delete, layers),
          _buildActionButton(LayerAction.mergeBelow, layers),
          _buildActionButton(
            LayerAction.blendMode,
            layers,
            tooltip: '${l10n.layerBlendMode}\n"${blendModeToText(layer.blendMode, l10n)}"',
          ),
        ],
        if (this.layer.backgroundColor != null)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.largest),
            child: ColorPreview(
              color: this.layer.backgroundColor ?? AppColors.transparent,
              onPressed: () {
                showColorPicker(
                  context: context,
                  title: l10n.layerBackgroundColor,
                  color: this.layer.backgroundColor ?? AppColors.transparent,
                  onSelectedColor: (Color color) {
                    this.layer.backgroundColor = color;
                    layer.clearCache();
                    layers.update();
                  },
                );
              },
            ),
          ),
        _buildActionButton(LayerAction.alphaLock, layers, key: Keys.layerAlphaLockButton),
        if (_isOffered(LayerAction.clipToBelow))
          _buildActionButton(LayerAction.clipToBelow, layers, key: Keys.layerClipToBelowButton),
        _buildActionButton(LayerAction.modify, layers, key: Keys.layerModifyButton),
      ],
    );
  }

  /// Builds the layer name widget.
  Widget _buildLayerName(LayersProvider layers) {
    final AppLocalizations l10n = context.l10n;
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final bool hasBoundedWidth = constraints.hasBoundedWidth;
        return Row(
          mainAxisSize: hasBoundedWidth ? MainAxisSize.max : MainAxisSize.min,
          children: <Widget>[
            // The selected layer shows both states on its own buttons.
            if (layer.isClippedToBelow && !isSelected) _buildStateIcon(LayerAction.clipToBelow),
            if (layer.preserveAlpha && !isSelected) _buildStateIcon(LayerAction.alphaLock),
            if (layer.parentGroupName.isNotEmpty)
              Opacity(
                opacity: AppVisual.half,
                child: AppText('${layer.parentGroupName}.'),
              ),
            _flexibleForWidth(
              hasBoundedWidth: hasBoundedWidth,
              child: GestureDetector(
                onLongPress: () async {
                  await renameLayer();
                },
                child: AppText(
                  layer.name,
                  variant: AppTextVariant.bodyBold,
                  color: isSelected ? AppColors.blueShade100 : AppColors.grey400,
                ),
              ),
            ),
            _buildActionButton(
              LayerAction.lock,
              layers,
              key: Keys.layerToggleLockButton,
              defaultColor: AppColors.grey400,
            ),
            _buildActionButton(
              LayerAction.visibility,
              layers,
              tooltip: l10n.layerToggleVisibility,
            ),
            Builder(
              builder: (BuildContext buttonContext) => AppPopupMenuButton<LayerAction>(
                itemBuilder: (BuildContext _) => _buildPopupMenuItems(),
                onSelected: (LayerAction action) => _performAction(action, layers, menuAnchor: buttonContext),
                child: const AppSvgIcon(icon: AppIcon.more),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Builds the popup menu items for the layer selector.
  List<AppPopupMenuItem<LayerAction>> _buildPopupMenuItems() {
    final AppLocalizations l10n = context.l10n;
    return <AppPopupMenuItem<LayerAction>>[
      for (final LayerAction action in LayerAction.values)
        if (_isOffered(action))
          buildMenuItem<LayerAction>(
            value: action,
            text: action.label(l10n, layer),
            icon: action.icon(layer),
            iconColor: action.iconColor(layer),
          ),
    ];
  }

  /// Builds the icon that shows the state [action] toggles.
  Widget _buildStateIcon(LayerAction action) => AppSvgIcon(icon: action.icon(layer), color: action.iconColor(layer));

  /// Builds the thumbnail preview widget.
  Widget _buildThumbnailPreview(
    LayersProvider layers,
    LayerProvider layer,
  ) {
    return SizedBox(
      height: AppLayout.layerPreviewSize,
      width: AppLayout.layerPreviewSize,
      child: ContainerSlider(
        key: ValueKey<String>(layer.name + layer.id),
        minValue: 0.0,
        maxValue: 1.0,
        initialValue: layer.opacity,
        onSlideStart: () {
          // appProvider.update();
        },
        onChanged: (double value) => layer.opacity = value,
        onChangeEnd: (double value) {
          layer.opacity = value;
          layer.clearCache();
          layers.update();
        },
        onSlideEnd: () => layers.update(),
        child: LayerThumbnail(layer: layer),
      ),
    );
  }

  /// Builds the thumbnail preview and visibility widget.
  Widget _buildThumbnailPreviewAndVisibility(
    LayersProvider layers,
    LayerProvider layer,
  ) {
    return Builder(
      builder: (BuildContext thumbnailContext) => GestureDetector(
        onLongPress: () async {
          final LayerAction? action = await showAppMenuBelow<LayerAction>(
            context: thumbnailContext,
            items: _buildPopupMenuItems(),
          );
          if (action != null && thumbnailContext.mounted) {
            await _performAction(action, layers, menuAnchor: thumbnailContext);
          }
        },
        child: Stack(
          alignment: Alignment.topCenter,
          children: <Widget>[
            _buildThumbnailPreview(layers, layer),
            if (minimal)
              Positioned(
                top: AppSpacing.thin,
                right: AppSpacing.thin,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (final LayerAction badge in <LayerAction>[
                      if (layer.isClippedToBelow) LayerAction.clipToBelow,
                      if (layer.preserveAlpha) LayerAction.alphaLock,
                      if (layer.isLocked) LayerAction.lock,
                      if (!layer.isVisible) LayerAction.visibility,
                    ])
                      _buildStateIcon(badge),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Wraps [child] to fill the row when its width is bounded, or to shrink-wrap
  /// it otherwise (an unbounded row cannot host an [Expanded]).
  Widget _flexibleForWidth({required bool hasBoundedWidth, required Widget child}) {
    return Flexible(
      fit: hasBoundedWidth ? FlexFit.tight : FlexFit.loose,
      child: child,
    );
  }

  /// Whether [action] makes sense on this layer now. The bottom layer has
  /// nothing to be clipped to, but one that already is can be released.
  bool _isOffered(LayerAction action) {
    if (action == LayerAction.clipToBelow) {
      return layer.isClippedToBelow || layer != layers.list.last;
    }
    return allowRemoveLayer || !action.requiresRemovableLayer;
  }

  /// Floats the current layer into modify mode.
  Future<void> _onModifyLayer(LayersProvider layers) async {
    final AppProvider appProvider = AppProvider.of(context);
    layers.selectedLayerIndex = layers.getLayerIndex(layer);

    if (!guardSelectedLayerUnlocked(context, appProvider)) {
      return;
    }

    await appProvider.modifySelectedLayer();
  }

  /// Performs [action] on this layer, from either its button or its menu.
  /// [menuAnchor] is that control, which a further menu opens beside.
  Future<void> _performAction(
    LayerAction action,
    LayersProvider layers, {
    required BuildContext menuAnchor,
  }) async {
    switch (action) {
      case LayerAction.rename:
        await renameLayer();
      case LayerAction.modify:
        await _onModifyLayer(layers);
      case LayerAction.addAbove:
        layers.addLayerAbove(undoName: context.l10n.layerAdd, layer: layer);
      case LayerAction.delete:
        if (allowRemoveLayer) {
          layers.deleteLayer(layer, undoName: context.l10n.layerDelete);
        }
      case LayerAction.mergeBelow:
        if (layer != layers.list.last) {
          final int index = layers.getLayerIndex(layer);
          layers.mergeLayers(index, index + 1);
        }
      case LayerAction.blendMode:
        await _pickBlendMode(menuAnchor, layer);
      case LayerAction.alphaLock:
        layers.layersToggleAlphaLock(layer);
      case LayerAction.clipToBelow:
        layers.layersToggleClipToBelow(layer);
      case LayerAction.lock:
        layers.layersToggleLock(layer);
      case LayerAction.visibility:
        layers.layersToggleVisibility(layer);
      case LayerAction.hideOthers:
        layers.hideShowAllExcept(layer, false);
        layers.update();
      case LayerAction.showAll:
        layers.hideShowAllExcept(layer, true);
        layers.update();
    }
  }

  /// Opens the blend-mode menu for [targetLayer] and applies the choice
  /// (undoable).
  ///
  /// Dismissing the menu leaves the current blend mode untouched.
  Future<void> _pickBlendMode(BuildContext menuContext, LayerProvider targetLayer) async {
    final String undoName = context.l10n.layerChangeBlendMode;
    final BlendMode? picked = await showBlendModeMenu(
      context: menuContext,
      selectedBlendMode: targetLayer.blendMode,
    );
    if (picked != null) {
      layers.setLayerBlendMode(targetLayer, picked, undoName: undoName);
    }
  }
}
