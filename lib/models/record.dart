import 'package:hive/hive.dart';

part 'record.g.dart';

@HiveType(typeId: 0)
class Record extends HiveObject {
  @HiveField(0)
  String customerName;

  @HiveField(1)
  String buildingName;

  @HiveField(2)
  String floorName;

  @HiveField(3)
  List<Sensor> sensors;

  Record({
    required this.customerName,
    required this.buildingName,
    required this.floorName,
    required this.sensors,
  });
}

@HiveType(typeId: 1)
class Sensor extends HiveObject {
  @HiveField(0)
  String sensorId;

  @HiveField(1)
  String seatName;

  Sensor({
    required this.sensorId,
    required this.seatName,
  });
}
