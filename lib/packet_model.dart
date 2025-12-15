import 'dart:typed_data';

class PacketModel {
  final int version;
  final int type;
  final int apid;
  final int sequenceFlags;
  final int sequenceCount;
  final int length;

  final double temperature;
  final double batteryVoltage;
  final int gyroX;
  final int gyroY;
  final int gyroZ;
  final double q0, q1, q2, q3;
  final int lat;
  final int lon;
  final int alt;

  PacketModel({
    required this.version,
    required this.type,
    required this.apid,
    required this.sequenceFlags,
    required this.sequenceCount,
    required this.length,
    required this.temperature,
    required this.batteryVoltage,
    required this.gyroX,
    required this.gyroY,
    required this.gyroZ,
    required this.q0,
    required this.q1,
    required this.q2,
    required this.q3,
    required this.lat,
    required this.lon,
    required this.alt,
  });

  factory PacketModel.decode(Uint8List data) {
    if (data.length < 6) throw FormatException('Packet too short for header');
    final header1 = (data[0] << 8) | data[1];
    final version = (header1 >> 13) & 0x7;
    final type = (header1 >> 12) & 0x1;
    final apid = header1 & 0x7FF;

    final header2 = (data[2] << 8) | data[3];
    final sequenceFlags = (header2 >> 14) & 0x3;
    final sequenceCount = header2 & 0x3FFF;

    final length = (data[4] << 8) | data[5];
    if (data.length < 6 + length) throw FormatException('Packet shorter than packetLength');

    final payload = data.sublist(6, 6 + length);
    final bd = ByteData.sublistView(payload);

    int offset = 0;
    int readUint16() {
      final v = bd.getUint16(offset, Endian.big);
      offset += 2;
      return v;
    }

    int readInt16() {
      final v = bd.getInt16(offset, Endian.big);
      offset += 2;
      return v;
    }

    double readFloat32() {
      final v = bd.getFloat32(offset, Endian.big);
      offset += 4;
      return v;
    }

    int readInt32() {
      final v = bd.getInt32(offset, Endian.big);
      offset += 4;
      return v;
    }

    final tempRaw = readUint16();
    final battRaw = readUint16();
    final gx = readInt16();
    final gy = readInt16();
    final gz = readInt16();
    final q0 = readFloat32();
    final q1 = readFloat32();
    final q2 = readFloat32();
    final q3 = readFloat32();
    final lat = readInt32();
    final lon = readInt32();
    final alt = readInt32();

    return PacketModel(
      version: version,
      type: type,
      apid: apid,
      sequenceFlags: sequenceFlags,
      sequenceCount: sequenceCount,
      length: length,
      temperature: tempRaw / 100.0,
      batteryVoltage: battRaw.toDouble(),
      gyroX: gx,
      gyroY: gy,
      gyroZ: gz,
      q0: q0,
      q1: q1,
      q2: q2,
      q3: q3,
      lat: lat,
      lon: lon,
      alt: alt,
    );
  }
}
