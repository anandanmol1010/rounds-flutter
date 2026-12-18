import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/visits.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Visits store;
  late Directory dir;
  Future<Visits> open() async => Visits(
    await databaseFactoryFfi.openDatabase(
      '${dir.path}/test.db',
      options: OpenDatabaseOptions(version: 1, onCreate: Visits.create),
    ),
  );
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('rounds');
    store = await open();
  });
  tearDown(() async {
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('failed visit survives restart and retries once even after midnight', () async {
    final date = DateTime(2026, 12, 17, 23, 59);
    await store.save(
      ' Kiran Stores ',
      Outcome.order,
      'Delivered',
      photo: Uint8List.fromList([1, 2]),
      at: date,
    );
    await store.sync((_) async => throw const SocketException('offline'));
    await store.db.close();
    store = await open();
    expect(await store.pending(), 1);
    expect(await store.today(DateTime(2026, 12, 18)), isEmpty);
    final row = (await store.today(date)).single;
    expect(row['shop'], 'Kiran Stores');
    expect(row['synced'], 0);
    int sends = 0;
    Future<void> send(VisitRow data) async {
      sends++;
      expect(data['id'], row['id']);
      expect(data['photo'], [1, 2]);
    }

    await store.sync(send);
    await store.sync(send);
    expect(sends, 1);
    expect((await store.today(date)).single['synced'], 1);
  });
  test('network loss stops the batch and leaves all remaining visits queued', () async {
    await store.save('North', Outcome.order, '');
    await store.save('South', Outcome.followUp, 'Return tomorrow');
    var attempts = 0;
    await store.sync((_) async {
      attempts++;
      throw const ConnectionLost();
    });
    expect(attempts, 1);
    expect(await store.pending(), 2);
    await store.sync(store.accept);
    expect(await store.pending(), 0);
    expect(await store.db.query('inbox'), hasLength(2));
  });

  test('lost acknowledgment, overlapping retries and duplicate delivery', () async {
    await store.save('First', Outcome.closed, '');
    await store.save('Second', Outcome.followUp, 'Call on Monday');
    Future<void> deliver(VisitRow data) async {
      await store.accept(data);
      if (data['shop'] == 'First') {
        throw const SocketException('lost acknowledgment');
      }
    }

    await Future.wait([store.sync(deliver), store.sync(deliver)]);
    expect(await store.pending(), 1);
    await store.sync(store.accept);
    expect(await store.pending(), 0);
    expect(await store.db.query('inbox'), hasLength(2));
  });
}
