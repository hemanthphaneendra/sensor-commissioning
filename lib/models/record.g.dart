// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'record.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class RecordAdapter extends TypeAdapter<Record> {
  @override
  final int typeId = 0;

  @override
  Record read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Record(
      customerName: fields[0] as String,
      buildingName: fields[1] as String,
      floorName: fields[2] as String,
      sensors: (fields[3] as List).cast<Sensor>(),
    );
  }

  @override
  void write(BinaryWriter writer, Record obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.customerName)
      ..writeByte(1)
      ..write(obj.buildingName)
      ..writeByte(2)
      ..write(obj.floorName)
      ..writeByte(3)
      ..write(obj.sensors);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SensorAdapter extends TypeAdapter<Sensor> {
  @override
  final int typeId = 1;

  @override
  Sensor read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Sensor(
      sensorId: fields[0] as String,
      seatName: fields[1] as String,
    );
  }

  @override
  void write(BinaryWriter writer, Sensor obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.sensorId)
      ..writeByte(1)
      ..write(obj.seatName);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SensorAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
