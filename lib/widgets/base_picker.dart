import 'package:flutter/widgets.dart';
import 'package:fpaint/widgets/material_free.dart';

/// A generic base picker widget that can handle different value types.
///
/// It shows its title and value above its control, inline in the side panel or
/// as a dialog of its own ([showPicker]).
abstract class BasePicker<T> extends StatefulWidget {
  /// Creates a [BasePicker].
  const BasePicker({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.min,
    this.max,
    this.divisions,
    this.isDialog = false,
    this.titleIcon,
  });

  /// The number of divisions for the slider (optional).
  final int? divisions;

  /// Whether the picker is a dialog, its title and value being the dialog's.
  final bool isDialog;

  /// The maximum value of the picker (optional).
  final T? max;

  /// The minimum value of the picker (optional).
  final T? min;

  /// A callback that is called when the value of the picker changes.
  final ValueChanged<T> onChanged;

  /// The title of the picker.
  final String title;

  /// The icon before the title of a dialog.
  final Widget? titleIcon;

  /// The current value of the picker.
  final T value;

  /// Creates the state for this picker.
  @override
  BasePickerState<T> createState();
}

/// The base state for picker widgets.
abstract class BasePickerState<T> extends State<BasePicker<T>> {
  late T _value;

  @override
  void initState() {
    super.initState();
    _value = clampValue(widget.value);
  }

  @override
  void didUpdateWidget(covariant BasePicker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value || oldWidget.min != widget.min || oldWidget.max != widget.max) {
      setState(() {
        _value = clampValue(widget.value);
      });
    }
  }

  /// Builds the picker UI.
  @override
  Widget build(BuildContext context) {
    if (widget.isDialog) {
      return AppDialog(
        title: widget.title,
        titleIcon: widget.titleIcon,
        titleTrailing: AppText(formatValue(_value)),
        content: buildPickerWidget(),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            // The title yields before the value does: the value is the reason
            // the row exists, and a long title (or a wide locale) would
            // otherwise push the pair past the panel width and overflow.
            Flexible(child: AppText(widget.title)),
            AppText(formatValue(_value)),
          ],
        ),
        buildPickerWidget(),
      ],
    );
  }

  /// Builds the specific picker widget (slider, dropdown, etc.).
  Widget buildPickerWidget();

  /// Clamps the value to the min/max bounds if they are provided.
  T clampValue(T value);

  /// Gets the current value.
  T get currentValue => _value;

  /// Formats the value for display.
  String formatValue(T value);

  /// Updates the value and notifies the parent.
  void updateValue(T newValue) {
    final T clampedValue = clampValue(newValue);
    setState(() {
      _value = clampedValue;
    });
    widget.onChanged(clampedValue);
  }
}

/// Shows [picker], built with [BasePicker.isDialog], over the canvas it
/// adjusts.
Future<void> showPicker<T>({
  required BuildContext context,
  required BasePicker<T> picker,
}) => showAppAdjustment<void>(context: context, builder: (BuildContext _) => picker);

/// Shows several related controls, [child], over the canvas they adjust.
///
/// [titleTrailing] is the switch that turns the whole feature on, if it has
/// one.
Future<void> showPickerDialog({
  required BuildContext context,
  required String title,
  required Widget child,
  Widget? titleIcon,
  Widget? titleTrailing,
}) {
  return showAppAdjustment<void>(
    context: context,
    builder: (BuildContext _) => AppDialog(
      title: title,
      titleIcon: titleIcon,
      titleTrailing: titleTrailing,
      content: child,
    ),
  );
}
