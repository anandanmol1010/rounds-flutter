import 'dart:io';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

enum Outcome {
  order('Order taken'),
  followUp('Follow up'),
  noOrder('No order'),
  closed('Shop closed');

  const Outcome(this.label);
  final String label;
}

typedef VisitRow = Map<String, Object?>;
typedef Sender = Future<void> Function(VisitRow visit);

/// A network-wide failure, as opposed to one rejected visit.
class ConnectionLost implements Exception {
  const ConnectionLost();
}

class Visits {
  Visits(this.db);
  final Database db;
  static Future<void> create(Database db, int version) async {
    await db.execute('''CREATE TABLE visits (
 id TEXT PRIMARY KEY, shop TEXT NOT NULL, outcome TEXT NOT NULL,
 note TEXT NOT NULL, created INTEGER NOT NULL, photo BLOB,
 synced INTEGER NOT NULL DEFAULT 0)''');
    await db.execute('CREATE INDEX by_day ON visits(created)');
    await db.execute('CREATE INDEX queue ON visits(synced,created)');
    // Separate durable inbox for the demo endpoint.
    await db.execute('CREATE TABLE inbox AS SELECT * FROM visits WHERE 0');
    await db.execute('CREATE UNIQUE INDEX receipt ON inbox(id)');
  }

  Future<void> save(
    String shop,
    Outcome outcome,
    String note, {
    Uint8List? photo,
    DateTime? at,
  }) async {
    if (shop.trim().isEmpty) throw ArgumentError('Enter a shop name');
    await db.insert('visits', {
      'id': const Uuid().v4(),
      'shop': shop.trim(),
      'note': note.trim(),
      'outcome': outcome.name,
      'created': (at ?? DateTime.now()).millisecondsSinceEpoch,
      'photo': photo,
    });
  }

  Future<List<VisitRow>> today(DateTime now) {
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);
    return db.rawQuery(
      '''SELECT id,shop,note,outcome,created,synced,photo IS NOT NULL AS hasPhoto
 FROM visits WHERE created >= ? AND created < ? ORDER BY created DESC,rowid DESC''',
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
  }

  Future<int> pending() async =>
      Sqflite.firstIntValue(await db.rawQuery('SELECT count(*) FROM visits WHERE synced=0'))!;
  Future<VisitRow> read(String id) async =>
      (await db.query('visits', where: 'id=?', whereArgs: [id])).single;

  Future<void> accept(VisitRow visit) async {
    await db.insert('inbox', visit, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  bool _busy = false;
  Future<void> sync(Sender send, {Future<void> Function()? onAck}) async {
    if (_busy) return;
    _busy = true;
    try {
      final ids = await db.query('visits', columns: ['id'], where: 'synced=0', orderBy: 'created');
      for (final row in ids) {
        final id = row['id'] as String;
        final visit = await read(id);
        try {
          await send(visit).timeout(const Duration(seconds: 10));
        } on ConnectionLost {
          // The rest of the queue also needs a connection.
          break;
        } on Exception {
          // Leave this row queued. One failed upload shouldn't block later visits.
          continue;
        }
        await db.update('visits', {'synced': 1}, where: 'id=?', whereArgs: [id]);
        await onAck?.call();
      }
    } finally {
      _busy = false;
    }
  }
}

Future<bool> hasConnection() async {
  if (Platform.isAndroid) {
    return await const MethodChannel('rounds/network').invokeMethod<bool>('connected') ?? false;
  }
  final interfaces = await NetworkInterface.list();
  return interfaces.any((i) => i.addresses.any((a) => !a.isLinkLocal && !a.isLoopback));
}
