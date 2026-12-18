import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/main.dart';
import 'package:rounds/visits.dart';

class Demo extends Fake implements Visits {
  final rows = <VisitRow>[];
  bool storageFull = false;
  @override
  Future<int> pending() async => rows.where((v) => v['synced'] == 0).length;
  @override
  Future<List<VisitRow>> today(DateTime now) async => rows;
  @override
  Future<void> save(
    String shop,
    Outcome outcome,
    String note, {
    Uint8List? photo,
    DateTime? at,
  }) async {
    if (storageFull) throw const FileSystemException('Disk full');
    rows.insert(0, {
      'shop': shop,
      'outcome': outcome.name,
      'note': note,
      'created': (at ?? DateTime(2026, 1, 1, 11, 45)).millisecondsSinceEpoch,
      'synced': at == null ? 0 : 1,
      'hasPhoto': 0,
    });
  }
}

class RetryDemo extends Demo {
  int attempts = 0;
  @override
  Future<void> sync(Sender send, {Future<void> Function()? onAck}) async {
    attempts++;
    try {
      await send(rows.single);
    } on Exception {
      return;
    }
    await onAck?.call();
  }

  @override
  Future<void> accept(VisitRow visit) async {
    visit['synced'] = 1;
  }
}

void main() {
  testWidgets('a failed local write preserves the form and can be retried', (tester) async {
    final demo = Demo()..storageFull = true;
    await tester.pumpWidget(Rounds(demo, connected: () async => false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log visit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Corner Shop');
    await tester.tap(find.text('Order taken'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(find.textContaining('wasn’t saved'), findsOneWidget);
    expect(find.text('Corner Shop'), findsOneWidget);
    expect(demo.rows, isEmpty);
    demo.storageFull = false;
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(demo.rows.single['shop'], 'Corner Shop');
    expect(find.text('Pending'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a dropped connection during upload retries on the next timer tick', (tester) async {
    final demo = RetryDemo();
    await demo.save('Corner Shop', Outcome.order, '');
    var online = true;
    await tester.pumpWidget(Rounds(demo, connected: () async => online));
    await tester.pump();
    expect(demo.attempts, 1);
    online = false;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    online = true;
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(seconds: 1));
    expect(demo.attempts, 2);
    expect(find.text('Synced'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('validate, log offline and see pending visit', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    const preview = bool.fromEnvironment('PREVIEW');
    if (preview) {
      await tester.runAsync(() async {
        for (final pair in {
          'DM': 'assets/DM.ttf',
          'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
        }.entries) {
          await (FontLoader(pair.key)..addFont(rootBundle.load(pair.value))).load();
        }
      });
    }
    Future<void> shot(String name) async {
      if (!preview) return;
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('docs').createSync();
        File('docs/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    final demo = Demo();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: Rounds(demo, connected: () async => false),
      ),
    );
    await tester.pumpAndSettle();
    await shot('empty');
    await tester.tap(find.text('Log visit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save visit'));
    await tester.pump();
    expect(find.text('Enter a shop name.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Mehta General Store');
    await tester.tap(find.text('Follow up'));
    await tester.enterText(find.byType(TextField).last, 'Owner asked for a price list on Friday.');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await shot('entry');
    await demo.save('City Bakery', Outcome.closed, '', at: DateTime(2026, 1, 1, 10, 30));
    await demo.save(
      'Patel Supermart',
      Outcome.order,
      'Two cartons for Monday delivery.',
      at: DateTime(2026, 1, 1, 11, 10),
    );
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Mehta General Store'), findsOneWidget);
    await shot('today');
    await tester.pumpWidget(const SizedBox());
  });
}
