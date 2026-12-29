import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/app_segmented_control.dart';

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

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.medium, 0, AppSpacing.medium, AppSpacing.medium),
      child: AppSegmentedControl<CompactPanelSection>(
        segments: <AppSegment<CompactPanelSection>>[
          AppSegment<CompactPanelSection>(
            key: Keys.compactPanelToolsTab,
            value: CompactPanelSection.tools,
            label: l10n.sidePanelToolsSection,
          ),
          AppSegment<CompactPanelSection>(
            key: Keys.compactPanelLayersTab,
            value: CompactPanelSection.layers,
            label: l10n.sidePanelLayersSection,
          ),
        ],
        selected: shellProvider.compactPanelSection,
        onSelected: shellProvider.openCompactPanel,
      ),
    );
  }
}
