import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/app_buttons.dart';

/// The Tools and Layers tabs on top of the compact layout's panel.
class CompactPanelTabs extends StatelessWidget {
  /// Creates the tabs, switching [shellProvider]'s panel section.
  const CompactPanelTabs({
    super.key,
    required this.shellProvider,
  });

  /// The shell state holding the section on show.
  final ShellProvider shellProvider;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return Row(
      children: <Widget>[
        _buildTab(Keys.compactPanelToolsTab, l10n.sidePanelToolsSection, CompactPanelSection.tools),
        _buildTab(Keys.compactPanelLayersTab, l10n.sidePanelLayersSection, CompactPanelSection.layers),
      ],
    );
  }

  /// One tab, underlined while its [section] is on show.
  Widget _buildTab(Key key, String label, CompactPanelSection section) {
    final bool isSelected = shellProvider.compactPanelSection == section;

    return Expanded(
      child: Semantics(
        selected: isSelected,
        child: AppButton(
          key: key,
          padding: EdgeInsets.zero,
          onPressed: () => shellProvider.openCompactPanel(section),
          child: Container(
            height: AppLayout.compactPanelTabHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isSelected ? AppColors.primary : AppColors.shellChromeDivider,
                  width: AppStroke.regular,
                ),
              ),
            ),
            child: Text(
              label,
              style: AppTextStyle.bodyBold.copyWith(
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
