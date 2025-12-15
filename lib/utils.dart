import 'dart:math' as math;
import 'dart:typed_data';

Uint8List hexToBytes(String hex) {
  hex = hex.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
  if (hex.length % 2 != 0) throw FormatException('Hex length must be even');
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < hex.length; i += 2) {
    out[i ~/ 2] = int.parse(hex.substring(i, i + 2), radix: 16);
  }
  return out;
}

double quaternionToYaw(double w, double x, double y, double z) {
  // yaw (z-axis rotation) in degrees from quaternion (w, x, y, z)
  final sinyCosp = 2.0 * (w * z + x * y);
  final cosyCosp = 1.0 - 2.0 * (y * y + z * z);
  final yaw = math.atan2(sinyCosp, cosyCosp) * 180.0 / math.pi;
  return yaw;
}