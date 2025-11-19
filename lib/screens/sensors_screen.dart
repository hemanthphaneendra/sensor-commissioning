import 'package:flutter/material.dart';
import 'package:flutter_barcode_scanner/flutter_barcode_scanner.dart';
import 'package:hive/hive.dart'; // Add this import
import 'package:sensor_commissioning/widgets/dialog.dart';
import '../widgets/labeled_text_input.dart';
import '../models/record.dart';

class SensorsScreen extends StatefulWidget {
  final String title;
  final String floorName;
  final List<Sensor> initialSensors;
  final int recordKey;
  final Box<Record> recordsBox;
  final String buildingName;

  const SensorsScreen({
    super.key,
    required this.title,
    required this.floorName,
    this.initialSensors = const [],
    required this.recordKey,
    required this.recordsBox,
    required this.buildingName,
  });

  @override
  State<SensorsScreen> createState() => _SensorsScreenState();
}

class _SensorsScreenState extends State<SensorsScreen> {
  late List<Sensor> sensors;

  @override
  void initState() {
    super.initState();
    sensors = List<Sensor>.from(widget.initialSensors);
  }

  Future<void> _saveToRecord() async {
    try {
      // Check if the recordKey is valid for the current box
      if (widget.recordKey >= widget.recordsBox.length || widget.recordKey < 0) {
        print('Error: Record key ${widget.recordKey} is out of range. Box length: ${widget.recordsBox.length}');

        // Try to find a matching record by customer, building, and floor name
        int? validKey;
        for (int i = 0; i < widget.recordsBox.length; i++) {
          final record = widget.recordsBox.getAt(i);
          if (record != null &&
              record.floorName == widget.floorName &&
              "${record.customerName} - ${record.buildingName}" == widget.title) {
            validKey = i;
            break;
          }
        }

        if (validKey != null) {
          print('Found matching record at key: $validKey');
          // Update using the correct key
          await _saveToRecordWithKey(validKey);
        } else {
          print('No matching record found. Creating new record.');
          await _createNewRecord();
        }
        return;
      }

      // Get the current record using the recordKey
      final currentRecord = widget.recordsBox.getAt(widget.recordKey);
      if (currentRecord == null) {
        print('Error: Record at key ${widget.recordKey} not found');
        return;
      }

      await _saveToRecordWithKey(widget.recordKey);
    } catch (e) {
      print('Error saving to record: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save sensors: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveToRecordWithKey(int key) async {
    final currentRecord = widget.recordsBox.getAt(key);
    if (currentRecord == null) return;

    // Create updated record with current sensor data
    final updatedRecord = Record(
      customerName: currentRecord.customerName,
      buildingName: currentRecord.buildingName,
      floorName: currentRecord.floorName,
      sensors: sensors.map((s) => Sensor(
        sensorId: s.sensorId ?? "",
        seatName: s.seatName ?? "",
      )).toList(),
    );

    // Save the updated record back to Hive
    await widget.recordsBox.putAt(key, updatedRecord);

    // Force Hive to write to disk immediately
    await widget.recordsBox.flush();

    print('Successfully saved ${sensors.length} sensors to record at key $key');
  }

  Future<void> _createNewRecord() async {
    // Extract customer and building names from the title
    final titleParts = widget.title.split(' - ');
    final customerName = titleParts.isNotEmpty ? titleParts[0] : 'Unknown Customer';
    final buildingName = titleParts.length > 1 ? titleParts[1] : 'Unknown Building';

    final newRecord = Record(
      customerName: customerName,
      buildingName: buildingName,
      floorName: widget.floorName,
      sensors: sensors.map((s) => Sensor(
        sensorId: s.sensorId ?? "",
        seatName: s.seatName ?? "",
      )).toList(),
    );

    await widget.recordsBox.add(newRecord);
    await widget.recordsBox.flush();

    print('Created new record with ${sensors.length} sensors');
  }

  void _showSensorDialog({Sensor? existingSensor, int? index}) {
    final sensorIdController = TextEditingController(
      text: existingSensor?.sensorId ?? "",
    );
    final seatNameController = TextEditingController(
      text: existingSensor?.seatName ?? "",
    );

    final isEditMode = existingSensor != null;
    String? errorMessage;

    context.showModal((context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return AppModal(
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isEditMode ? 'Edit Sensor' : 'Scan Sensor',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(
                  height: 22,
                  width: 40,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    alignment: Alignment.topCenter,
                    icon: const Icon(
                      Icons.close,
                      color: Color(0xFF707070),
                      size: 22,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      color: Colors.red.withOpacity(0.1),
                    ),
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                // Sensor ID + Scan button
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: LabeledTextInput(
                        label: 'Sensor ID',
                        controller: sensorIdController,
                        hintText: 'Enter sensor ID',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: Column(
                        children: [
                          const SizedBox(height: 25),
                          ElevatedButton(
                            onPressed: () async {
                              String scannedCode =
                              await FlutterBarcodeScanner.scanBarcode(
                                '#ff6666',
                                'Cancel',
                                true,
                                ScanMode.BARCODE,
                              );
                              if (scannedCode != '-1') {
                                setModalState(() {
                                  sensorIdController.text = scannedCode;
                                });
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF3D87FF),
                              padding:
                              const EdgeInsets.symmetric(vertical: 17),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.qr_code_scanner,
                                    size: 18, color: Colors.white),
                                SizedBox(width: 5),
                                Text(
                                  'Scan',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LabeledTextInput(
                  label: 'Seat Name',
                  controller: seatNameController,
                  hintText: 'Enter seat name',
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.black,
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.arrow_back, size: 18),
                            SizedBox(width: 5),
                            Text('Back'),
                            SizedBox(width: 5),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 30),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final seat = seatNameController.text.trim();
                          final sensorId = sensorIdController.text.trim();

                          if (seat.isEmpty || sensorId.isEmpty) {
                            setModalState(() {
                              errorMessage = 'Please enter both fields';
                            });
                            return;
                          }

                          // Check across all records of the same customer + building
                          bool sensorIdExistsInBuilding = false;
                          for (int i = 0; i < widget.recordsBox.length; i++) {
                            final record = widget.recordsBox.getAt(i);
                            if (record != null &&
                                record.buildingName == widget.buildingName) {
                              for (final s in record.sensors) {
                                if (s.sensorId.toLowerCase() == sensorId.toLowerCase()) {
                                  // Allow if editing same sensor
                                  if (!(isEditMode && index != null && s.sensorId == sensors[index].sensorId)) {
                                    sensorIdExistsInBuilding = true;
                                    break;
                                  }
                                }
                              }
                            }
                            if (sensorIdExistsInBuilding) break;
                          }

                          if (sensorIdExistsInBuilding) {
                            setModalState(() {
                              errorMessage = 'A Sensor with this ID already exists in this building!';
                            });
                            return;
                          }

                          final duplicate = sensors.indexWhere(
                                (s) =>
                            s.seatName.toLowerCase() ==
                                seat.toLowerCase() &&
                                (index == null || index != sensors.indexOf(s)),
                          );

                          if (duplicate != -1 && !isEditMode) {
                            setModalState(() {
                              errorMessage =
                              'A Sensor with this Seat Name already exists on this floor!';
                            });
                            return;
                          }

                          // Update the local sensors list
                          setState(() {
                            if (isEditMode && index != null) {
                              sensors[index] = Sensor(
                                sensorId: sensorId,
                                seatName: seat,
                              );
                            } else {
                              sensors.add(Sensor(
                                sensorId: sensorId,
                                seatName: seat,
                              ));
                            }
                          });

                          // Save to record immediately
                          await _saveToRecord();

                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0xFF3D87FF),
                          side: const BorderSide(color: Color(0xFF3D87FF)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            SizedBox(width: 5),
                            Text('Save'),
                            SizedBox(width: 5),
                            Icon(Icons.check, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF021E4A), Color(0xFF1565C0)],
              ),
            ),
            child: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
              title: Text(
                "${widget.title} - Sensors",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3D87FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: () => _showSensorDialog(),
                    icon: const Icon(Icons.qr_code_scanner, size: 18),
                    label: const Text(
                      "Scan Sensor",
                      style: TextStyle(fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        backgroundColor: const Color(0xFFF5F5F5),
        body: Padding(
          padding: const EdgeInsets.all(12.0),
          child: sensors.isEmpty
              ? Center(
            child: Text(
              "No sensors found.\nScan a sensor to get started.",
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          )
              : Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Table(
              border: TableBorder.symmetric(
                inside:
                const BorderSide(color: Color(0xFFE0E0E0)),
              ),
              columnWidths: const {
                0: FixedColumnWidth(50),
                1: FlexColumnWidth(),
                2: FlexColumnWidth(),
                3: FlexColumnWidth(),
                4: FixedColumnWidth(50),
                5: FixedColumnWidth(50),
              },
              children: [
                const TableRow(
                  decoration: BoxDecoration(color: Color(0xFFEFEFEF)),
                  children: [
                    _TableHeaderCell("Sl. No."),
                    _TableHeaderCell("Floor Name"),
                    _TableHeaderCell("Seat Name"),
                    _TableHeaderCell("Sensor ID"),
                    _TableHeaderCell("Edit"),
                    _TableHeaderCell("Delete"),
                  ],
                ),
                for (int i = 0; i < sensors.length; i++)
                  TableRow(
                    children: [
                      _TableCell(text: "${i + 1}"),
                      _TableCell(text: widget.floorName),
                      _TableCell(text: sensors[i].seatName),
                      _TableCell(text: sensors[i].sensorId),
                      _IconCell(
                        icon: Icons.edit,
                        color: Colors.blue,
                        onTap: () {
                          _showSensorDialog(
                            existingSensor: sensors[i],
                            index: i,
                          );
                        },
                      ),
                      _IconCell(
                        icon: Icons.delete,
                        color: Colors.red,
                        onTap: () async { // Make this async
                          setState(() {
                            sensors.removeAt(i);
                          });
                          // Save to record after deletion
                          await _saveToRecord();
                        },
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------- Table cell widgets -------------
class _TableHeaderCell extends StatelessWidget {
  final String text;
  const _TableHeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
      const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Text(
        text,
        style:
        const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _TableCell extends StatelessWidget {
  final String text;
  const _TableCell({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
      const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _IconCell extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _IconCell({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}