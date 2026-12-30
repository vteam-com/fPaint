import 'package:flutter/widgets.dart';
import 'package:fpaint/widgets/app_text.dart';

/// The [AppText] the project builds alike in several places.
class EllipsisAppText extends StatelessWidget {
  /// Creates the [AppText].
  const EllipsisAppText(this.data, {super.key});

  /// Passed to [AppText]'s `data`.
  final String data;

  @override
  Widget build(BuildContext context) {
    return AppText(data, maxLines: 1, overflow: TextOverflow.ellipsis);
  }
}
