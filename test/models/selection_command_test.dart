import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_en.dart';
import 'package:fpaint/models/selection_command.dart';

void main() {
  final AppLocalizations l10n = AppLocalizationsEn();

  group('SelectionCommand', () {
    test('every command has its own icon and a label', () {
      expect(
        SelectionCommand.values.map((SelectionCommand command) => command.icon).toSet().length,
        SelectionCommand.values.length,
      );
      for (final SelectionCommand command in SelectionCommand.values) {
        expect(command.label(l10n), isNotEmpty);
      }
    });

    test('tooltips advertise the bound shortcut when there is one', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      expect(SelectionCommand.copy.tooltip(l10n), '${l10n.copyToClipboard} (\u2318 + C)');
      expect(SelectionCommand.duplicate.tooltip(l10n), '${l10n.duplicate} (\u2318 + \u21E7 + D)');
      expect(SelectionCommand.cancel.tooltip(l10n), '${l10n.cancel} (Esc)');
      expect(SelectionCommand.invert.tooltip(l10n), l10n.toolInvert);
    });
  });
}
