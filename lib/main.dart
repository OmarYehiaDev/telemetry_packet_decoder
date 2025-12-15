import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'packet_model.dart';
import 'utils.dart';

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Telemetry Packet Decoder',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: TelemetryHome(),
    );
  }
}

class TelemetryHome extends StatefulWidget {
  const TelemetryHome({super.key});

  @override
  State<TelemetryHome> createState() => _TelemetryHomeState();
}

class _TelemetryHomeState extends State<TelemetryHome> {
  final _hexController = TextEditingController();
  final _wsController = TextEditingController(text: 'ws://localhost:8765');
  PacketModel? _lastPacket;
  WebSocketChannel? _channel;
  StreamSubscription? _wsSub;
  bool _connected = false;
  final List<String> _log = [];

  @override
  void dispose() {
    _hexController.dispose();
    _wsController.dispose();
    _disconnect();
    super.dispose();
  }

  void _decodeFromHex() {
    final hex = _hexController.text.trim();
    try {
      final bytes = hexToBytes(hex);
      final p = PacketModel.decode(bytes);
      setState(() {
        _lastPacket = p;
        _log.insert(0, "Decoded packet seq=${p.sequenceCount} apid=${p.apid}");
      });
    } catch (e) {
      _showError("Decode failed: $e");
    }
  }

  void _connect() {
    final url = _wsController.text.trim();
    try {
      _channel = WebSocketChannel.connect(Uri.parse(url));
      _wsSub = _channel!.stream.listen(
        (msg) {
          try {
            Uint8List bytes;
            if (msg is String) {
              bytes = hexToBytes(msg);
            } else if (msg is List<int>) {
              bytes = Uint8List.fromList(msg);
            } else {
              return;
            }
            final p = PacketModel.decode(bytes);
            setState(() {
              _lastPacket = p;
              _log.insert(0, "Stream packet seq=${p.sequenceCount} apid=${p.apid}");
            });
          } catch (e) {
            setState(() {
              _log.insert(0, "Stream decode error: $e");
            });
          }
        },
        onDone: () {
          setState(() {
            _connected = false;
            _log.insert(0, "WebSocket closed");
          });
        },
        onError: (err) {
          setState(() {
            _connected = false;
            _log.insert(0, "WebSocket error: $err");
          });
        },
      );
      setState(() {
        _connected = true;
        _log.insert(0, "Connected to $url");
      });
    } catch (e) {
      _showError("WebSocket connect failed: $e");
    }
  }

  void _disconnect() {
    _wsSub?.cancel();
    _channel?.sink.close();
    _wsSub = null;
    _channel = null;
    setState(() => _connected = false);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _buildPacketView() {
    final p = _lastPacket;
    if (p == null) return Center(child: Text('No packet decoded yet'));
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Header', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          _kv('Version', p.version),
          _kv('Type', p.type),
          _kv('APID', p.apid),
          _kv('Sequence Flags', p.sequenceFlags),
          _kv('Sequence Count', p.sequenceCount),
          _kv('Packet Length', p.length),
          Divider(),
          Text('Payload', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          _kv('Temperature (°C)', p.temperature.toStringAsFixed(2)),
          _kv('Battery (mV)', p.batteryVoltage.toStringAsFixed(0)),
          _kv('GyroX (mdps)', p.gyroX),
          _kv('GyroY (mdps)', p.gyroY),
          _kv('GyroZ (mdps)', p.gyroZ),
          _kv('Quaternion (q0,q1,q2,q3)', '${p.q0}, ${p.q1}, ${p.q2}, ${p.q3}'),
          _kv('Latitude (deg)', (p.lat / 1e7).toStringAsFixed(7)),
          _kv('Longitude (deg)', (p.lon / 1e7).toStringAsFixed(7)),
          _kv('Altitude (m)', (p.alt / 100.0).toStringAsFixed(2)),
          SizedBox(height: 12),
          _buildQuatPreview(p),
        ],
      ),
    );
  }

  Widget _buildQuatPreview(PacketModel p) {
    final yaw = quaternionToYaw(p.q0, p.q1, p.q2, p.q3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quaternion preview (yaw): ${yaw.toStringAsFixed(2)}°'),
        SizedBox(height: 8),
        Center(
          child: Transform.rotate(
            angle: yaw * math.pi / 180.0,
            child: Container(
              width: 120,
              height: 80,
              decoration: BoxDecoration(
                border: Border.all(width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(child: Icon(Icons.airplanemode_active, size: 36)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _kv(String k, Object v) => Padding(
    padding: EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k),
        Text(v.toString(), style: TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Telemetry Packet Decoder')),
      body: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              controller: _hexController,
              decoration: InputDecoration(
                labelText: 'Hex packet (no 0x, spaces allowed)',
                border: OutlineInputBorder(),
              ),
              minLines: 1,
              maxLines: 2,
            ),
            SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _decodeFromHex,
                  icon: Icon(Icons.bolt),
                  label: Text('Decode'),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _wsController,
                    decoration: InputDecoration(labelText: 'WebSocket (for live stream)'),
                  ),
                ),
                SizedBox(width: 8),
                _connected
                    ? ElevatedButton(
                        onPressed: _disconnect,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        child: Text('Disconnect'),
                      )
                    : ElevatedButton(onPressed: _connect, child: Text('Connect')),
              ],
            ),
            SizedBox(height: 12),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Card(
                      child: Padding(padding: EdgeInsets.all(12), child: _buildPacketView()),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    flex: 1,
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(8),
                        child: Column(
                          children: [
                            Text('Log', style: TextStyle(fontWeight: FontWeight.bold)),
                            Divider(),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _log.length,
                                itemBuilder: (_, i) => ListTile(dense: true, title: Text(_log[i])),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
