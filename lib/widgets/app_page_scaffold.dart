import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/app_scaffold.dart';
import 'package:fpaint/widgets/app_text.dart';

/// A full-screen page: a header bar with a back button and [title], above a
/// scrollable [child] column no wider than [contentWidth].
///
/// The bar and the content keep clear of the notch and the home indicator.
/// Shared by the settings and platforms pages.
class AppPageScaffold extends StatelessWidget {
  /// Creates an [AppPageScaffold].
  const AppPageScaffold({
    super.key,
    required this.title,
    required this.contentWidth,
    required this.child,
  });

  /// Scrollable page content.
  final Widget child;

  /// Greatest width of the content column.
  final double contentWidth;

  /// Page title shown in the header bar.
  final String title;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: Column(
        children: <Widget>[
          ColoredBox(
            color: AppColors.surface,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.small),
                child: Row(
                  spacing: AppSpacing.small,
                  children: <Widget>[
                    AppButtonIcon(
                      icon: AppIcon.chevronLeft,
                      tooltip: context.l10n.back,
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: AppText(
                        title,
                        variant: AppTextVariant.title,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.medium),
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: contentWidth),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
