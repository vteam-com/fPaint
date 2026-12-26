import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/shell_provider.dart';

const Size _phonePortrait = Size(393, 852);
const Size _phoneLandscape = Size(852, 393);
const Size _tabletPortrait = Size(820, 1180);
const Size _tabletLandscape = Size(1180, 820);

void main() {
  late ShellProvider provider;

  setUp(() {
    provider = ShellProvider();
    // Reset to defaults
    provider.loadedFileName = '';
    provider.deviceSizeSmall = false;
    provider.canvasPlacement = CanvasAutoPlacement.fit;
    provider.shellMode = ShellMode.full;
  });

  group('ShellProvider initial/default state', () {
    test('loadedFileName defaults to empty', () {
      expect(provider.loadedFileName, isEmpty);
    });

    test('deviceSizeSmall defaults to false', () {
      expect(provider.deviceSizeSmall, isFalse);
    });

    test('canvasPlacement defaults to fit', () {
      expect(provider.canvasPlacement, CanvasAutoPlacement.fit);
    });

    test('shellMode defaults to full', () {
      expect(provider.shellMode, ShellMode.full);
    });

    test('isSidePanelExpanded defaults to true', () {
      expect(provider.isSidePanelExpanded, isTrue);
    });

    test('showMenu defaults to false', () {
      expect(provider.showMenu, isFalse);
    });
  });

  group('loadedFileName', () {
    test('can be set and read', () {
      provider.loadedFileName = 'test.png';
      expect(provider.loadedFileName, 'test.png');
    });

    test('can be cleared', () {
      provider.loadedFileName = 'test.ora';
      provider.loadedFileName = '';
      expect(provider.loadedFileName, isEmpty);
    });
  });

  group('shellMode', () {
    test('can be set to hidden', () {
      provider.shellMode = ShellMode.hidden;
      expect(provider.shellMode, ShellMode.hidden);
    });

    test('can be set to minimal', () {
      provider.shellMode = ShellMode.minimal;
      expect(provider.shellMode, ShellMode.minimal);
    });

    test('can be set to full', () {
      provider.shellMode = ShellMode.hidden;
      provider.shellMode = ShellMode.full;
      expect(provider.shellMode, ShellMode.full);
    });

    test('mainScreenLayoutListenable ignores non-layout shell updates', () {
      int providerNotifications = 0;
      int mainScreenLayoutNotifications = 0;

      provider.addListener(() => providerNotifications++);
      provider.mainScreenLayoutListenable.addListener(() => mainScreenLayoutNotifications++);

      provider.requestCanvasFit();

      expect(providerNotifications, 1);
      expect(mainScreenLayoutNotifications, 0);

      // Pen differs from every platform's starting modality, so this is a real change.
      provider.interactionInputModality = InteractionInputModality.pen;

      expect(providerNotifications, 2);
      expect(mainScreenLayoutNotifications, 0);

      provider.deviceSizeSmall = true;

      expect(providerNotifications, 3);
      expect(mainScreenLayoutNotifications, 1);

      provider.shellMode = ShellMode.hidden;

      expect(providerNotifications, 4);
      expect(mainScreenLayoutNotifications, 2);
    });
  });

  group('isSidePanelExpanded', () {
    test('setting to false notifies listeners', () {
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);
      provider.isSidePanelExpanded = false;
      expect(provider.isSidePanelExpanded, isFalse);
      expect(notifyCount, 1);
    });

    test('setting to true notifies listeners', () {
      provider.isSidePanelExpanded = false;
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);
      provider.isSidePanelExpanded = true;
      expect(provider.isSidePanelExpanded, isTrue);
      expect(notifyCount, 1);
    });

    test('sidePanelExpandedListenable ignores unrelated shell updates', () {
      int providerNotifications = 0;
      int sidePanelExpandedNotifications = 0;

      provider.addListener(() => providerNotifications++);
      provider.sidePanelExpandedListenable.addListener(() => sidePanelExpandedNotifications++);

      provider.showMenu = true;

      expect(providerNotifications, 1);
      expect(sidePanelExpandedNotifications, 0);

      provider.isSidePanelExpanded = false;

      expect(providerNotifications, 2);
      expect(sidePanelExpandedNotifications, 1);
    });
  });

  group('showMenu', () {
    test('setting to true notifies listeners', () {
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);
      provider.showMenu = true;
      expect(provider.showMenu, isTrue);
      expect(notifyCount, 1);
    });

    test('setting to false notifies listeners', () {
      provider.showMenu = true;
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);
      provider.showMenu = false;
      expect(provider.showMenu, isFalse);
      expect(notifyCount, 1);
    });

    test('toggling works correctly', () {
      expect(provider.showMenu, isFalse);
      provider.showMenu = true;
      expect(provider.showMenu, isTrue);
      provider.showMenu = false;
      expect(provider.showMenu, isFalse);
    });
  });

  group('canvasPlacement', () {
    test('can be set to manual', () {
      provider.canvasPlacement = CanvasAutoPlacement.manual;
      expect(provider.canvasPlacement, CanvasAutoPlacement.manual);
    });

    test('can be set back to fit', () {
      provider.canvasPlacement = CanvasAutoPlacement.manual;
      provider.canvasPlacement = CanvasAutoPlacement.fit;
      expect(provider.canvasPlacement, CanvasAutoPlacement.fit);
    });

    test('requestCanvasFit sets placement to fit', () {
      provider.canvasPlacement = CanvasAutoPlacement.manual;
      provider.requestCanvasFit();
      expect(provider.canvasPlacement, CanvasAutoPlacement.fit);
    });
  });

  group('deviceSizeSmall', () {
    test('can be set to true', () {
      provider.deviceSizeSmall = true;
      expect(provider.deviceSizeSmall, isTrue);
    });

    test('can be set to false', () {
      provider.deviceSizeSmall = true;
      provider.deviceSizeSmall = false;
      expect(provider.deviceSizeSmall, isFalse);
    });
  });

  group('update', () {
    test('notifies listeners', () {
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);
      provider.update();
      expect(notifyCount, 1);
    });

    test('multiple calls notify multiple times', () {
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);
      provider.update();
      provider.update();
      provider.update();
      expect(notifyCount, 3);
    });
  });

  group('ShellMode enum', () {
    test('has all expected values', () {
      expect(
        ShellMode.values,
        containsAll(<ShellMode>[
          ShellMode.hidden,
          ShellMode.minimal,
          ShellMode.full,
        ]),
      );
    });

    test('has exactly 3 values', () {
      expect(ShellMode.values.length, 3);
    });
  });

  group('window size class', () {
    test('comes from the editor size: width, and height for a phone in landscape', () {
      expect(WindowSizeClass.fromSize(_phonePortrait), WindowSizeClass.compact);
      expect(WindowSizeClass.fromSize(_phoneLandscape), WindowSizeClass.compact);
      expect(WindowSizeClass.fromSize(_tabletPortrait), WindowSizeClass.medium);
      expect(WindowSizeClass.fromSize(_tabletLandscape), WindowSizeClass.expanded);
      expect(
        WindowSizeClass.fromSize(
          const Size(AppLayout.compactWidthBreakpoint, AppLayout.compactHeightBreakpoint),
        ),
        WindowSizeClass.medium,
      );
      expect(
        WindowSizeClass.fromSize(
          const Size(AppLayout.expandedWidthBreakpoint, AppLayout.compactHeightBreakpoint),
        ),
        WindowSizeClass.expanded,
      );
    });

    test('defaults to expanded with the panel expanded', () {
      expect(ShellProvider().windowSizeClass, WindowSizeClass.expanded);
      expect(ShellProvider().isSidePanelExpanded, isTrue);
    });

    test('remembers the panel state per size class; medium starts as the rail', () {
      provider.windowSizeClass = WindowSizeClass.medium;
      expect(provider.isSidePanelExpanded, isFalse);

      provider.isSidePanelExpanded = true;
      provider.windowSizeClass = WindowSizeClass.expanded;
      provider.isSidePanelExpanded = false;

      provider.windowSizeClass = WindowSizeClass.medium;
      expect(provider.isSidePanelExpanded, isTrue);
      provider.windowSizeClass = WindowSizeClass.expanded;
      expect(provider.isSidePanelExpanded, isFalse);
      provider.windowSizeClass = WindowSizeClass.compact;
      expect(provider.isSidePanelExpanded, isTrue);
    });

    test('a size-class change rebuilds the layout and the panel', () {
      int layoutNotifications = 0;
      int panelNotifications = 0;
      provider.mainScreenLayoutListenable.addListener(() => layoutNotifications++);
      provider.sidePanelExpandedListenable.addListener(() => panelNotifications++);

      provider.windowSizeClass = WindowSizeClass.medium;
      provider.windowSizeClass = WindowSizeClass.medium;

      expect(layoutNotifications, 1);
      expect(panelNotifications, 1);
    });

    test('deviceSizeSmall maps onto the compact class for older hosts', () {
      provider.windowSizeClass = WindowSizeClass.medium;
      provider.deviceSizeSmall = false;
      expect(provider.windowSizeClass, WindowSizeClass.medium);

      provider.deviceSizeSmall = true;
      expect(provider.windowSizeClass, WindowSizeClass.compact);
      expect(provider.deviceSizeSmall, isTrue);

      provider.syncDeviceSizeSmall(true);
      expect(provider.windowSizeClass, WindowSizeClass.compact);
      provider.syncDeviceSizeSmall(false);
      expect(provider.windowSizeClass, WindowSizeClass.expanded);
    });

    testWidgets('syncWindowSizeClass is silent during layout and announces the change after the frame', (
      WidgetTester tester,
    ) async {
      int notifications = 0;
      provider.addListener(() => notifications++);

      provider.syncWindowSizeClass(WindowSizeClass.compact);
      provider.syncWindowSizeClass(WindowSizeClass.compact);
      expect(provider.windowSizeClass, WindowSizeClass.compact);
      expect(notifications, 0);

      tester.binding.scheduleFrame();
      await tester.pump();
      expect(notifications, 1);
    });

    test('the full side panel shows when expanded beside the canvas or open over it', () {
      expect(provider.isFullSidePanelVisible, isTrue);

      provider.isSidePanelExpanded = false;
      expect(provider.isFullSidePanelVisible, isFalse, reason: 'the collapsed rail');

      provider.windowSizeClass = WindowSizeClass.medium;
      expect(provider.isFullSidePanelVisible, isFalse, reason: 'medium starts as the rail');
      provider.isSidePanelExpanded = true;
      expect(provider.isFullSidePanelVisible, isTrue);

      provider.windowSizeClass = WindowSizeClass.compact;
      expect(provider.isFullSidePanelVisible, isFalse, reason: 'the overlay starts closed');
      provider.showMenu = true;
      expect(provider.isFullSidePanelVisible, isTrue, reason: 'the open overlay');

      provider.shellMode = ShellMode.hidden;
      expect(provider.isFullSidePanelVisible, isFalse, reason: 'the full surface canvas');
    });
  });

  group('control size and input', () {
    test('the setting fixes the profile or follows the input', () {
      int notifications = 0;
      provider.addListener(() => notifications++);
      provider.interactionInputModality = InteractionInputModality.mouse;
      expect(provider.interactionLayoutProfile, same(AppInteractionProfiles.mouse));

      provider.controlSize = ControlSize.large;
      provider.controlSize = ControlSize.large;
      expect(provider.interactionLayoutProfile, same(AppInteractionProfiles.touch));
      expect(notifications, 2);

      provider.syncControlSize(ControlSize.compact);
      expect(provider.controlSize, ControlSize.compact);
      expect(notifications, 2);
    });

    test('a completed contact records its input; a pen sizes like touch', () {
      provider.registerPointerContact(PointerDeviceKind.touch);
      expect(provider.interactionInputModality, InteractionInputModality.touch);

      provider.registerPointerContact(PointerDeviceKind.mouse);
      expect(provider.interactionInputModality, InteractionInputModality.mouse);

      provider.registerPointerContact(PointerDeviceKind.stylus);
      expect(provider.interactionInputModality, InteractionInputModality.pen);
      expect(provider.interactionLayoutProfile, same(AppInteractionProfiles.touch));
    });

    test('maps every pointer kind', () {
      expect(interactionInputModalityForPointer(PointerDeviceKind.invertedStylus), InteractionInputModality.pen);
      expect(interactionInputModalityForPointer(PointerDeviceKind.trackpad), InteractionInputModality.mouse);
      expect(interactionInputModalityForPointer(PointerDeviceKind.unknown), InteractionInputModality.mouse);
    });
  });
}
