import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

class SqlCipherScreen extends StatefulWidget {
  const SqlCipherScreen({super.key});

  @override
  State<SqlCipherScreen> createState() => _SqlCipherScreenState();
}

class _SqlCipherScreenState extends State<SqlCipherScreen> {
  static const int _rowCount = 1000;
  static const _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  final List<String> _log = [];
  bool _running = false;
  _BenchmarkResult? _encrypted;
  _BenchmarkResult? _plain;

  void _addLog(String msg) {
    if (!mounted) return;
    setState(() => _log.insert(0, msg));
  }

  Future<void> _runBenchmark() async {
    setState(() {
      _running = true;
      _log.clear();
      _encrypted = null;
      _plain = null;
    });

    try {
      // Key management
      String? key = await _secureStorage.read(key: 'poc_db_key_v2');
      if (key == null) {
        key = 'secpat-poc-${DateTime.now().millisecondsSinceEpoch}';
        await _secureStorage.write(key: 'poc_db_key_v2', value: key);
        _addLog('🔑 Kunci baru dibuat di EncryptedSharedPreferences');
      } else {
        _addLog('🔑 Kunci lama dimuat');
      }

      // Benchmark ENCRYPTED
      _addLog('🔐 Benchmark DB terenkripsi ($_rowCount rows)…');
      final enc = await _benchmarkDb(encrypted: true, key: key);
      if (!mounted) return;
      setState(() => _encrypted = enc);
      _addLog('✅ Encrypted — open: ${enc.openMs}ms | insert: ${enc.insertMs}ms | select: ${enc.selectMs}ms');

      // Benchmark PLAIN
      _addLog('📂 Benchmark DB plain ($_rowCount rows)…');
      final plain = await _benchmarkDb(encrypted: false, key: null);
      if (!mounted) return;
      setState(() => _plain = plain);
      _addLog('✅ Plain — open: ${plain.openMs}ms | insert: ${plain.insertMs}ms | select: ${plain.selectMs}ms');

      // Overhead
      final iOvh = plain.insertMs > 0 ? enc.insertMs / plain.insertMs : 0.0;
      final sOvh = plain.selectMs > 0 ? enc.selectMs / plain.selectMs : 0.0;
      _addLog('📊 Overhead insert: ${iOvh.toStringAsFixed(2)}×  |  select: ${sOvh.toStringAsFixed(2)}×');
      _addLog(
        'Cold ≤300ms: ${enc.openMs <= 300 ? "✓" : "✗"}  |  '
        'Insert ≤2×: ${iOvh <= 2.0 ? "✓" : "✗"}  |  '
        'Select ≤1.5×: ${sOvh <= 1.5 ? "✓" : "✗"}',
      );
    } catch (e, st) {
      _addLog('❌ Error: $e');
      debugPrint('SQLCipher error: $e\n$st');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<_BenchmarkResult> _benchmarkDb({
    required bool encrypted,
    String? key,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(
      dir.path,
      encrypted ? 'poc_enc_v2.db' : 'poc_plain_v2.db',
    );

    // Delete existing
    final f = File(dbPath);
    if (f.existsSync()) f.deleteSync();

    // Open
    final openStart = DateTime.now();
    final db = await openDatabase(
      dbPath,
      password: encrypted ? key : null,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE events (
            id TEXT PRIMARY KEY,
            type TEXT NOT NULL,
            payload TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
      },
    );
    final openMs = DateTime.now().difference(openStart).inMilliseconds;

    // Insert batch
    final insertStart = DateTime.now();
    final batch = db.batch();
    for (int i = 0; i < _rowCount; i++) {
      batch.insert('events', {
        'id': 'evt-$i',
        'type': 'patrol.checkpoint_scanned',
        'payload': '{"cp":"cp-$i","lat":-6.2,"lng":106.8}',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    }
    await batch.commit(noResult: true);
    final insertMs = DateTime.now().difference(insertStart).inMilliseconds;

    // Select all
    final selectStart = DateTime.now();
    final rows = await db.query('events');
    final selectMs = DateTime.now().difference(selectStart).inMilliseconds;

    await db.close();
    if (f.existsSync()) f.deleteSync();

    return _BenchmarkResult(
      openMs: openMs,
      insertMs: insertMs,
      selectMs: selectMs,
      rowCount: rows.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen 4 — SQLCipher'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {
              _log.clear();
              _encrypted = null;
              _plain = null;
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_encrypted != null && _plain != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: _ResultCard(
                  encrypted: _encrypted!, plain: _plain!, rowCount: _rowCount),
            ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: FilledButton.icon(
              onPressed: _running ? null : _runBenchmark,
              icon: _running
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.play_arrow),
              label: Text(_running
                  ? 'Benchmarking…'
                  : 'Jalankan Benchmark ($_rowCount rows)'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.purple.shade700,
                minimumSize: const Size.fromHeight(44),
              ),
            ),
          ),

          Expanded(
            child: _log.isEmpty
                ? const Center(
                    child: Text(
                      'Tekan tombol untuk memulai.\n'
                      'Mengukur overhead SQLCipher vs SQLite plain.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _log.length,
                    itemBuilder: (ctx, i) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(_log[i],
                          style: const TextStyle(
                              fontSize: 12, fontFamily: 'monospace')),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BenchmarkResult {
  final int openMs, insertMs, selectMs, rowCount;
  _BenchmarkResult(
      {required this.openMs,
      required this.insertMs,
      required this.selectMs,
      required this.rowCount});
}

class _ResultCard extends StatelessWidget {
  final _BenchmarkResult encrypted, plain;
  final int rowCount;
  const _ResultCard(
      {required this.encrypted, required this.plain, required this.rowCount});

  String _ovh(int e, int p) =>
      p > 0 ? '${(e / p).toStringAsFixed(2)}×' : '—';

  @override
  Widget build(BuildContext context) {
    final iOvh = plain.insertMs > 0 ? encrypted.insertMs / plain.insertMs : 0.0;
    final sOvh = plain.selectMs > 0 ? encrypted.selectMs / plain.selectMs : 0.0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hasil — $rowCount rows',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _Row('', 'Encrypted', 'Plain', 'Overhead', header: true),
            _Row('Open (cold)', '${encrypted.openMs}ms', '${plain.openMs}ms',
                _ovh(encrypted.openMs, plain.openMs)),
            _Row('Insert $rowCount', '${encrypted.insertMs}ms',
                '${plain.insertMs}ms', _ovh(encrypted.insertMs, plain.insertMs)),
            _Row('Select $rowCount', '${encrypted.selectMs}ms',
                '${plain.selectMs}ms', _ovh(encrypted.selectMs, plain.selectMs)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _Badge('Open ≤300ms', encrypted.openMs <= 300),
                _Badge('Insert ≤2×', iOvh <= 2.0),
                _Badge('Select ≤1.5×', sOvh <= 1.5),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String a, b, c, d;
  final bool header;
  const _Row(this.a, this.b, this.c, this.d, {this.header = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
        fontSize: 12, fontWeight: header ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(a, style: style)),
          Expanded(flex: 2, child: Text(b, style: style, textAlign: TextAlign.center)),
          Expanded(flex: 2, child: Text(c, style: style, textAlign: TextAlign.center)),
          Expanded(flex: 2, child: Text(d, style: style, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final bool pass;
  const _Badge(this.label, this.pass);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: pass ? Colors.green.shade100 : Colors.red.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '${pass ? "✓" : "✗"} $label',
        style: TextStyle(
          fontSize: 11,
          color: pass ? Colors.green.shade800 : Colors.red.shade800,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
