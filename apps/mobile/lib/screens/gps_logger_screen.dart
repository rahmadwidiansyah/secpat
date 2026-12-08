import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class GpsLoggerScreen extends StatefulWidget {
  const GpsLoggerScreen({super.key});

  @override
  State<GpsLoggerScreen> createState() => _GpsLoggerScreenState();
}

class _GpsLoggerScreenState extends State<GpsLoggerScreen> {
  static const int _timeoutSeconds = 10;

  final List<_GpsResult> _results = [];
  bool _running = false;
  int _attempt = 0;
  String _status = 'Tekan "Ambil Lokasi" untuk mulai.';
  String? _permError;

  Future<bool> _ensurePermission() async {
    // Cek apakah location service aktif
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _permError = 'Location service mati. Aktifkan GPS di Settings.');
      return false;
    }

    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      setState(() => _permError =
          'Izin lokasi ditolak. Buka Settings > App > SecPat > Izin > Lokasi.');
      return false;
    }

    setState(() => _permError = null);
    return true;
  }

  Future<void> _fetchLocation() async {
    final ok = await _ensurePermission();
    if (!ok) return;

    setState(() {
      _running = true;
      _attempt++;
      _status = 'Mengambil koordinat… (timeout ${_timeoutSeconds}s)';
    });

    final startTime = DateTime.now();
    bool timedOut = false;
    Position? pos;

    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: _timeoutSeconds),
        ),
      );
    } on TimeoutException {
      timedOut = true;
    } on LocationServiceDisabledException {
      setState(() {
        _running = false;
        _status = 'GPS dimatikan saat pengambilan.';
      });
      return;
    } catch (_) {
      timedOut = true;
    }

    final elapsed = DateTime.now().difference(startTime).inMilliseconds;

    setState(() {
      _running = false;
      _results.insert(
        0,
        _GpsResult(
          index: _attempt,
          ttfMs: elapsed,
          lat: pos?.latitude,
          lng: pos?.longitude,
          accuracyM: pos?.accuracy,
          timedOut: timedOut,
        ),
      );
      _status = timedOut
          ? 'Timeout ${_timeoutSeconds}s — null coords (behavior indoor OK)'
          : 'OK: ${pos!.accuracy.toStringAsFixed(1)}m dalam ${elapsed}ms';
    });
  }

  int get _avgTtf {
    if (_results.isEmpty) return 0;
    return (_results.map((r) => r.ttfMs).reduce((a, b) => a + b) /
            _results.length)
        .round();
  }

  double get _avgAccuracy {
    final v = _results.where((r) => r.accuracyM != null).toList();
    if (v.isEmpty) return 0;
    return v.map((r) => r.accuracyM!).reduce((a, b) => a + b) / v.length;
  }

  int get _timeoutCount => _results.where((r) => r.timedOut).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen 2 — GPS Logger'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {
              _results.clear();
              _attempt = 0;
              _status = 'Tekan "Ambil Lokasi" untuk mulai.';
              _permError = null;
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          // Error banner
          if (_permError != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(_permError!,
                  style: TextStyle(color: Colors.red.shade800, fontSize: 13)),
            ),

          // Status
          Container(
            width: double.infinity,
            margin: EdgeInsets.fromLTRB(12, _permError == null ? 12 : 0, 12, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Text(_status,
                style:
                    TextStyle(color: Colors.green.shade900, fontSize: 13)),
          ),

          // Stats
          Container(
            margin: const EdgeInsets.only(top: 8),
            color: Colors.green.shade50,
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Stat('Attempts', '$_attempt'),
                _Stat('Timeouts', '$_timeoutCount'),
                _Stat('Avg TTF', '${_avgTtf}ms'),
                _Stat(
                  'Avg Acc',
                  _avgAccuracy > 0
                      ? '${_avgAccuracy.toStringAsFixed(1)}m'
                      : '—',
                ),
              ],
            ),
          ),

          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Lakukan di 3 kondisi:\n'
              '① Outdoor/parkiran  ② Indoor dekat jendela  ③ Indoor jauh jendela\n'
              'Target timeout = ${_timeoutSeconds}s, accuracy ≤ 20m',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ),

          // Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: FilledButton.icon(
              onPressed: _running ? null : _fetchLocation,
              icon: _running
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.my_location),
              label: Text(_running ? 'Mengambil…' : 'Ambil Lokasi'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                minimumSize: const Size.fromHeight(44),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Results
          Expanded(
            child: _results.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada data.\nTap "Ambil Lokasi" di berbagai kondisi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _results.length,
                    itemBuilder: (ctx, i) {
                      final r = _results[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          dense: true,
                          leading: CircleAvatar(
                            radius: 14,
                            backgroundColor: r.timedOut
                                ? Colors.red.shade100
                                : Colors.green.shade100,
                            child: Icon(
                              r.timedOut ? Icons.gps_off : Icons.gps_fixed,
                              size: 16,
                              color: r.timedOut
                                  ? Colors.red
                                  : Colors.green.shade700,
                            ),
                          ),
                          title: r.timedOut
                              ? Text('TIMEOUT — null coords',
                                  style: TextStyle(
                                      color: Colors.red.shade700,
                                      fontSize: 13))
                              : Text(
                                  '${r.lat!.toStringAsFixed(5)}, '
                                  '${r.lng!.toStringAsFixed(5)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                          subtitle: Text(
                            'TTF: ${r.ttfMs}ms'
                            '${r.accuracyM != null ? "  |  Acc: ${r.accuracyM!.toStringAsFixed(1)}m" : ""}',
                            style: TextStyle(
                              fontSize: 11,
                              color: (r.accuracyM != null &&
                                      r.accuracyM! > 20)
                                  ? Colors.orange.shade700
                                  : Colors.grey.shade700,
                            ),
                          ),
                          trailing: Text('#${r.index}',
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey)),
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
                'accuracy: high  |  timeout: ${_timeoutSeconds}s\n'
                'Timeout ${_timeoutCount}/${_attempt}  |  '
                'Avg acc: ${_avgAccuracy > 0 ? "${_avgAccuracy.toStringAsFixed(1)}m" : "n/a"}\n'
                'Indoor null coords: OK per spec',
                style:
                    const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}

class _GpsResult {
  final int index;
  final int ttfMs;
  final double? lat;
  final double? lng;
  final double? accuracyM;
  final bool timedOut;
  _GpsResult({
    required this.index,
    required this.ttfMs,
    this.lat,
    this.lng,
    this.accuracyM,
    required this.timedOut,
  });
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
        Text(value,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold)),
        Text(label,
            style:
                const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
