import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_update_exception.dart';
import 'package:fpaint/pages/platforms_page.dart';
import 'package:fpaint/panels/side_panel/about.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/updates/app_release.dart';
import 'package:fpaint/updates/app_update_constants.dart';
import 'package:fpaint/updates/app_update_controller.dart';
import 'package:fpaint/updates/release_updater.dart';
import 'package:pub_semver/pub_semver.dart';

import '../helpers/widget_test_harness.dart';

const MethodChannel _urlLauncher = MethodChannel('plugins.flutter.io/url_launcher');

/// Answers each check and install when the test completes it.
class _FakeUpdater implements ReleaseUpdater {
  Completer<AppRelease?> check = Completer<AppRelease?>();
  final Completer<void> staging = Completer<void>();

  @override
  Future<AppRelease?> latestRelease() => check.future;

  @override
  Future<void> stage(AppRelease release) => staging.future;
}

AppRelease _release(int major) => AppRelease(version: Version(major, 0, 0), downloadUrl: Uri.parse('https://x.test/b'));

void main() {
  final AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));

  Future<void> openAbout(WidgetTester tester, {ReleaseUpdater? updater, bool checkForUpdates = false}) async {
    late BuildContext context;
    await tester.pumpWidget(
      InheritedControllerScope<AppUpdateController>(
        controller: AppUpdateController(updater: updater, runningVersion: Version(2, 0, 0), quit: () {}),
        child: buildLocalizedScaffoldTestApp(
          bodyBuilder: (BuildContext bodyContext) {
            context = bodyContext;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    showAboutBox(context, checkForUpdates: checkForUpdates);
    await tester.pumpAndSettle();
  }

  testWidgets('checks on request: failed, then up to date', (WidgetTester tester) async {
    final _FakeUpdater updater = _FakeUpdater();
    await openAbout(tester, updater: updater);
    await tester.tap(find.text(l10n.checkForUpdates));
    await tester.pump();
    expect(find.text(l10n.updateChecking), findsOneWidget);
    expect(find.byKey(Keys.aboutCheckForUpdatesButton), findsNothing);

    updater.check.completeError(const AppUpdateException(AppUpdateFailure.network, 'x'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.updateCheckFailed), findsOneWidget);

    updater.check = Completer<AppRelease?>()..complete(_release(2));
    await tester.tap(find.byKey(Keys.aboutCheckForUpdatesButton));
    await tester.pumpAndSettle();
    expect(find.text(l10n.updateUpToDate), findsOneWidget);
  });

  testWidgets('checks as it opens, then installs the newer release', (WidgetTester tester) async {
    final _FakeUpdater updater = _FakeUpdater()..check.complete(_release(3));
    await openAbout(tester, updater: updater, checkForUpdates: true);
    expect(find.text(l10n.updateAvailable('3.0.0')), findsOneWidget);

    await tester.tap(find.byKey(Keys.aboutInstallUpdateButton));
    await tester.pump();
    expect(find.text(l10n.updateInstalling), findsOneWidget);

    updater.staging.completeError(const AppUpdateException(AppUpdateFailure.unpack, 'x'));
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.updateFailed), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('a build that does not update itself opens its download page', (WidgetTester tester) async {
    final List<MethodCall> calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncher, (MethodCall call) async {
      calls.add(call);
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncher, null));
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

    await openAbout(tester);
    await tester.tap(find.byKey(Keys.aboutCheckForUpdatesButton));
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;

    expect(calls.map((MethodCall call) => call.arguments.toString()).join(), contains(AppUpdates.latestReleasePage));
  });

  testWidgets('leads to the platforms page', (WidgetTester tester) async {
    await openAbout(tester);
    await tester.tap(find.text(l10n.platforms));
    await tester.pumpAndSettle();
    expect(find.byType(PlatformsPage), findsOneWidget);
  });
}
