import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/fpaint.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../example/main.dart';

const Size _desktopViewSize = Size(1600, 900);

/// Guards the package's embedding contract: the pub.dev example, which uses
/// only `package:fpaint/fpaint.dart`, mounts a working editor in a host app.
void main() {
  testWidgets('the example host app embeds a working editor through the public library', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = _desktopViewSize;
    tester.view.devicePixelRatio = AppMath.one.toDouble();
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const HostApp());
    await tester.pump();
    await tester.pump();

    expect(find.byType(MainScreen), findsOneWidget);
    expect(find.byType(MainView), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Let debounced thumbnail rebuilds run out before the host disposes the
    // editor's controllers.
    await tester.pump(AppDefaults.thumbnailDebounceDuration);
  });
}
