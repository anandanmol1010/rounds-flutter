import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'street.dart';
import 'visits.dart';
import 'entry.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  try {
    final db = await openDatabase(
      path.join(await getDatabasesPath(), 'rounds.db'),
      version: 1,
      onCreate: Visits.create,
    );
    runApp(Rounds(Visits(db)));
  } catch (_) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TextButton(
              onPressed: main,
              child: const Text('Couldn’t open visit log. Tap to retry.'),
            ),
          ),
        ),
      ),
    );
  }
}

class Rounds extends StatelessWidget {
  const Rounds(this.visits, {super.key, this.connected = hasConnection});
  final Visits visits;
  final Future<bool> Function() connected;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Rounds',
    theme: ThemeData(
      fontFamily: 'DM',
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: blue,
        surface: paper,
      ).copyWith(primary: blue, onSurface: ink),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: blue,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(58),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontFamily: 'DM', fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    ),
    home: Today(visits, connected),
  );
}

class Today extends StatefulWidget {
  const Today(this.visits, this.connected, {super.key});
  final Visits visits;
  final Future<bool> Function() connected;
  @override
  State<Today> createState() => _TodayState();
}

class _TodayState extends State<Today> {
  late final AppLifecycleListener lifecycle;
  late final Timer timer;
  List<VisitRow>? rows;
  int pending = 0;
  bool busy = false, online = false, failed = false;
  DateTime date = DateTime.now();
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: refresh);
    timer = Timer.periodic(const Duration(seconds: 10), (_) => refresh());
    refresh();
  }

  @override
  void dispose() {
    timer.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final now = DateTime.now();
    final data = await widget.visits.today(now);
    final count = await widget.visits.pending();
    if (mounted) {
      setState(() {
        date = now;
        rows = data;
        pending = count;
        failed = false;
      });
    }
  }

  Future<void> refresh() async {
    if (busy) {
      try {
        await load();
      } catch (_) {
        if (mounted) setState(() => failed = true);
      }
      return;
    }
    busy = true;
    try {
      await load();
      online = await widget.connected().catchError((_) => false);
      if (!mounted) return;
      setState(() {});
      if (online && pending > 0) {
        await widget.visits.sync((visit) async {
          await Future<void>.delayed(const Duration(milliseconds: 650));
          online = await widget.connected().catchError((_) => false);
          if (!online) throw const ConnectionLost();
          await widget.visits.accept(visit);
        }, onAck: load);
      }
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Widget _dayHeader() => SliverPadding(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
    sliver: SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat('EEEE, d MMMM').format(date).toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w800,
              color: blue,
            ),
          ),
          Row(
            children: [
              const Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Today',
                    style: TextStyle(
                      fontSize: 54,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -3,
                      color: ink,
                    ),
                  ),
                ),
              ),
              if (rows?.isNotEmpty == true)
                const CustomPaint(size: Size(128, 83), painter: Street()),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                rows?.length == 1 ? '1 visit' : '${rows?.length ?? 0} visits',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: ink),
              ),
              const Spacer(),
              if (pending > 0)
                Text(
                  '$pending pending',
                  style: const TextStyle(color: Color(0xffa1430c), fontWeight: FontWeight.bold),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: line, height: 1),
          if (failed) const Text('Couldn’t refresh visits. Tap Retry.'),
        ],
      ),
    ),
  );

  Future<void> add() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => Entry(widget.visits)),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Visit saved on this phone'), duration: Duration(seconds: 2)),
      );
      refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = failed
        ? 'Retry'
        : !online
        ? 'Offline'
        : pending == 0
        ? 'Up to date'
        : busy
        ? 'Syncing'
        : 'Retry sync';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 14, 0),
                  child: Row(
                    children: [
                      const Icon(Icons.route_rounded, color: blue, size: 30),
                      const SizedBox(width: 7),
                      const Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Rounds',
                            style: TextStyle(
                              fontSize: 23,
                              letterSpacing: -1,
                              fontWeight: FontWeight.w900,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: refresh,
                        icon: Icon(
                          !online
                              ? Icons.cloud_off_outlined
                              : pending > 0
                              ? Icons.sync
                              : Icons.cloud_done_outlined,
                          size: 19,
                        ),
                        label: Text(status),
                        style: TextButton.styleFrom(foregroundColor: online ? blue : muted),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: refresh,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        _dayHeader(),
                        if (rows == null || rows!.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (rows == null && !failed) const CircularProgressIndicator(),
                                  if (rows != null) ...[
                                    const CustomPaint(size: Size(240, 156), painter: Street()),
                                    const SizedBox(height: 22),
                                    const Text(
                                      'First stop of the day?',
                                      style: TextStyle(
                                        color: ink,
                                        fontSize: 23,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.8,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Log a visit here, even without signal.',
                                      style: TextStyle(color: muted, fontSize: 15),
                                    ),
                                    const SizedBox(height: 32),
                                  ],
                                ],
                              ),
                            ),
                          )
                        else
                          SliverList.builder(
                            itemCount: rows!.length,
                            itemBuilder: (_, i) => VisitTile(rows![i], widget.visits),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
                  child: FilledButton.icon(
                    onPressed: add,
                    icon: const Icon(Icons.add_rounded, size: 26),
                    label: const Text('Log visit'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class VisitTile extends StatelessWidget {
  const VisitTile(this.row, this.store, {super.key});
  final VisitRow row;
  final Visits store;
  @override
  Widget build(BuildContext context) {
    final synced = row['synced'] == 1;
    final outcome = Outcome.values.byName(row['outcome'] as String);
    final time = DateTime.fromMillisecondsSinceEpoch(row['created'] as int);
    final color = [const Color(0xff087355), blue, const Color(0xffa1430c), muted][outcome.index];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 62,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('hh:mm').format(time),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: ink,
                        ),
                      ),
                      Text(
                        DateFormat('a').format(time),
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row['shop'] as String,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: ink,
                          letterSpacing: -.6,
                        ),
                      ),
                      if (row['note'] != '')
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            row['note'] as String,
                            style: const TextStyle(color: muted, fontSize: 15),
                          ),
                        ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: .09),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              child: Text(
                                outcome.label,
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                synced ? Icons.cloud_done_outlined : Icons.schedule_rounded,
                                color: synced ? muted : const Color(0xffa1430c),
                                size: 16,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                synced ? 'Synced' : 'Pending',
                                style: const TextStyle(color: muted, fontSize: 13),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (row['hasPhoto'] == 1)
                  IconButton(
                    tooltip: 'View photo',
                    icon: const Icon(Icons.photo_outlined, color: blue),
                    onPressed: () async {
                      final data = await store.read(row['id'] as String);
                      if (context.mounted) {
                        showDialog<void>(
                          context: context,
                          builder: (_) => Dialog(
                            child: InteractiveViewer(
                              child: Image.memory(data['photo'] as Uint8List),
                            ),
                          ),
                        );
                      }
                    },
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: line),
        ],
      ),
    );
  }
}
