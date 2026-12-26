import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/widgets/file_drop_target_io.dart' as native;
import 'package:fpaint/widgets/file_drop_target_web.dart' as web;

const String _firstPath = '/tmp/first.png';
const String _secondPath = '/tmp/second.png';
const Key _childKey = Key('drop-child');

/// Drops [paths] on the [DropTarget] in the tree.
void _drop(WidgetTester tester, List<String> paths) {
  tester.widget<DropTarget>(find.byType(DropTarget)).onDragDone!(
    DropDoneDetails(
      files: <DropItem>[for (final String path in paths) DropItemFile(path)],
      localPosition: Offset.zero,
      globalPosition: Offset.zero,
    ),
  );
}

void main() {
  testWidgets('the native target opens the first dropped file that has a path', (WidgetTester tester) async {
    final List<String> opened = <String>[];
    await tester.pumpWidget(
      native.FileDropTarget(
        onFileDropped: opened.add,
        child: const SizedBox(key: _childKey),
      ),
    );

    expect(find.byKey(_childKey), findsOneWidget);
    _drop(tester, <String>['', _firstPath, _secondPath]);
    _drop(tester, <String>['']);

    expect(opened, <String>[_firstPath]);
  });

  testWidgets('the web target shows its child and takes no drops', (WidgetTester tester) async {
    await tester.pumpWidget(
      web.FileDropTarget(
        onFileDropped: (String _) {},
        child: const SizedBox(key: _childKey),
      ),
    );

    expect(find.byKey(_childKey), findsOneWidget);
    expect(find.byType(DropTarget), findsNothing);
  });
}
