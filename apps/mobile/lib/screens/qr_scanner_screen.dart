import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  static const int _debounceMs = 3000;

  // Biarkan MobileScanner widget handle lifecycle — JANGAN panggil start() manual
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    returnImage: false,
    autoStart: true,
  );

  final List<_ScanResult> _results = [];
  int _scanCount = 0;
  String? _lastCode;
  DateTime? _lastScanTime;
  DateTime? _readyForNextScan; // kapan debounce selesai = siap scan lagi
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _readyForNextScan = DateTime.now();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_paused) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;
    final code = barcodes.first.rawValue ?? '';
    if (code.isEmpty) return;

    final now = DateTime.now();

    // Debounce — skip jika QR sama dalam window
    if (_lastCode == code && _lastScanTime != null) {
      if (now.difference(_lastScanTime!).inMilliseconds < _debounceMs) return;
    }

    // Latency = waktu dari "siap scan" hingga deteksi berhasil
    final latency = _readyForNextScan != null
        ? now.difference(_readyForNextScan!).inMilliseconds
        : 0;

    _lastCode = code;
    _lastScanTime = now;
    // Next scan ready setelah debounce selesai
    _readyForNextScan = now.add(const Duration(milliseconds: _debounceMs));

    setState(() {
      _scanCount++;
      _results.insert(0, _ScanResult(
        index: _scanCount,
        code: code.length > 45 ? '${code.substring(0, 45)}…' : code,
        latencyMs: latency.clamp(0, 9999),
      ));
    });
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _controller.stop();
    } else {
      _controller.start();
    }
  }

  void _reset() {
    setState(() {
      _results.clear();
      _scanCount = 0;
      _lastCode = null;
      _lastScanTime = null;
    });
  }

  int get _medianLatency {
    if (_results.isEmpty) return 0;
    final sorted = [..._results.map((r) => r.latencyMs)]..sort();
    return sorted[sorted.length ~/ 2];
  }

  int get _avgLatency {
    if (_results.isEmpty) return 0;
    return (_results.map((r) => r.latencyMs).reduce((a, b) => a + b) /
            _results.length)
        .round();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen 1 — QR Scanner'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flashlight_on),
            onPressed: () => _controller.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reset,
          ),
        ],
      ),
      body: Column(
        children: [
          // Viewfinder — autoStart=true, widget manages permissions
          SizedBox(
            height: 220,
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
            ),
          ),

          // Stats
          Container(
            color: Colors.blue.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Stat('Scan', '$_scanCount'),
                _Stat('Avg', '$_avgLatency ms'),
                _Stat('Median', '$_medianLatency ms'),
                _Stat('Debounce', '$_debounceMs ms'),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: _togglePause,
              icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
              label: Text(_paused ? 'Resume' : 'Pause Scanner'),
              style: FilledButton.styleFrom(
                backgroundColor: _paused ? Colors.green.shade700 : Colors.blue.shade700,
                minimumSize: const Size.fromHeight(44),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  _paused ? Icons.pause_circle : Icons.fiber_manual_record,
                  color: _paused ? Colors.orange : Colors.green,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  _paused ? 'Paused' : 'Aktif — arahkan ke QR Code',
                  style: TextStyle(
                    fontSize: 12,
                    color: _paused ? Colors.orange : Colors.green.shade700,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: _results.isEmpty
                ? const Center(
                    child: Text(
                      'Scanner aktif otomatis.\nArahkan kamera ke QR Code mana saja.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _results.length,
                    itemBuilder: (ctx, i) {
                      final r = _results[i];
                      return ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.blue.shade100,
                          child: Text('${r.index}',
                              style: const TextStyle(fontSize: 11)),
                        ),
                        title: Text(r.code,
                            style: const TextStyle(fontSize: 12)),
                        trailing: Text(
                          '${r.latencyMs} ms',
                          style: TextStyle(
                            color: r.latencyMs < 1500
                                ? Colors.green.shade700
                                : Colors.orange.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      );
                    },
                  ),
          ),

          if (_results.isNotEmpty)
            Container(
              color: Colors.grey.shade100,
              padding: const EdgeInsets.all(10),
              child: Text(
                'PARAMETER KANDIDAT\n'
                'detectionSpeed: normal  |  debounce: ${_debounceMs}ms\n'
                'Median: ${_medianLatency}ms  |  '
                'Target ≤1500ms: ${_medianLatency <= 1500 ? "✓ PASS" : "✗ FAIL"}',
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}

class _ScanResult {
  final int index;
  final String code;
  final int latencyMs;
  _ScanResult({required this.index, required this.code, required this.latencyMs});
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
