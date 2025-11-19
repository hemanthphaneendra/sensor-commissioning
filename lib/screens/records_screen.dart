import 'dart:io';
import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sensor_commissioning/models/record.dart'; // <-- your Hive model
import 'package:sensor_commissioning/screens/sensors_screen.dart';
import 'package:sensor_commissioning/widgets/labeled_text_input.dart';
import 'package:share_plus/share_plus.dart';
import '../widgets/dialog.dart';

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  late Box<Record> recordsBox;

  @override
  void initState() {
    super.initState();
    recordsBox = Hive.box<Record>('records');
  }

  void _showCreateRecordDialog() {
    final customerController = TextEditingController();
    final buildingController = TextEditingController();
    final floorController = TextEditingController();

    String? errorMessage;
    context.showModal((context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return AppModal(
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Create New Record',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
            content: SingleChildScrollView(
              child: Column(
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
                  LabeledTextInput(
                    label: 'Customer Name',
                    controller: customerController,
                    hintText: 'Enter customer name',
                  ),
                  const SizedBox(height: 10),
                  LabeledTextInput(
                    label: 'Building Name',
                    controller: buildingController,
                    hintText: 'Enter building name',
                  ),
                  const SizedBox(height: 10),
                  LabeledTextInput(
                    label: 'Floor Name',
                    controller: floorController,
                    hintText: 'Enter floor name',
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
                            if (customerController.text.trim().isNotEmpty &&
                                buildingController.text.trim().isNotEmpty) {
                              final customerName = customerController.text
                                  .trim();
                              final buildingName = buildingController.text
                                  .trim();
                              final floorName = floorController.text.trim();

                              // Validate inputs
                              if (customerName.isEmpty ||
                                  buildingName.isEmpty ||
                                  floorName.isEmpty) {
                                setModalState(() {
                                  errorMessage = "All fields are required.";
                                });
                                return;
                              }
                              // Clear any previous error message
                              setModalState(() {
                                errorMessage = null;
                              });

                              // Check if a record with the same customer and building and floor name already exists
                              final existingRecords = recordsBox.values.where(
                                (record) =>
                                    record.customerName == customerName &&
                                    record.buildingName == buildingName &&
                                    record.floorName == floorName,
                              );
                              if (existingRecords.isNotEmpty) {
                                setModalState(() {
                                  errorMessage =
                                      "A record with the same customer, building, and floor already exists.";
                                });
                                return;
                              }
                              // Step 1: Close the modal first
                              Navigator.pop(context);

                              // Step 2: Create the record
                              final newRecord = Record(
                                customerName: customerController.text.trim(),
                                buildingName: buildingController.text.trim(),
                                floorName: floorController.text.trim(),
                                sensors: [],
                              );

                              final recordKey = await recordsBox.add(newRecord);
                              await recordsBox.flush();
                              setState(() {});

                              // Step 3: Navigate to SensorsScreen
                              if (mounted) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => SensorsScreen(
                                      title:
                                          "${newRecord.customerName} - ${newRecord.buildingName}",
                                      floorName: newRecord.floorName,
                                      initialSensors: [],
                                      recordKey: recordKey,
                                      recordsBox: recordsBox,
                                      buildingName: newRecord.buildingName,
                                    ),
                                  ),
                                ).then((sensors) async {
                                  if (mounted) {
                                    setState(() {});
                                  }
                                });
                              }
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Color(0xFF3D87FF),
                            side: const BorderSide(color: Color(0xFF3D87FF)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              SizedBox(width: 5),
                              Text('Next'),
                              SizedBox(width: 5),
                              Icon(Icons.arrow_forward, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }

  void _editRecord(int index) {
    final record = recordsBox.getAt(index);
    if (record == null) {
      // Refresh the UI if record doesn't exist
      setState(() {});
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SensorsScreen(
          title: "${record.customerName} - ${record.buildingName}",
          floorName: record.floorName,
          initialSensors: List<Sensor>.from(record.sensors),
          // Create a copy
          recordKey: index,
          recordsBox: recordsBox,
          buildingName: record.buildingName,
        ),
      ),
    ).then((result) {
      if (mounted) {
        setState(() {}); // Refresh the records list
      }
    });
  }

  Future<void> _shareRecordAsCSV(int index) async {
    try {
      final record = recordsBox.getAt(index);
      if (record == null) return;

      final recordName = "${record.customerName} - ${record.buildingName}";
      final floorName = record.floorName;
      final sensors = record.sensors;

      // Prepare CSV data
      List<List<dynamic>> csvData = [];

      // Add headers
      csvData.add(['Record Name', 'Floor Name', 'Sensor Seat', 'Sensor Id']);

      // Add a row for each sensor
      if (sensors.isEmpty) {
        csvData.add([recordName, floorName, 'No sensors', '']);
      } else {
        for (var sensor in sensors) {
          csvData.add([
            recordName,
            floorName,
            sensor.seatName,
            sensor.sensorId,
          ]);
        }
      }

      // Convert to CSV string
      String csvString = const ListToCsvConverter().convert(csvData);

      // Get temporary directory
      final directory = await getTemporaryDirectory();
      final fileName =
          '${recordName.replaceAll(RegExp(r"[^\w\s-]"), "_")}_sensors.csv';
      final file = File('${directory.path}/$fileName');

      await file.writeAsString(csvString);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Sensor data for $recordName',
        subject: 'Sensor Commissioning Data',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sharing CSV: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _showViewEditRecordDialog(int index) {
    final record = recordsBox.getAt(index);
    if (record == null) return;

    final customerController = TextEditingController(text: record.customerName);
    final buildingController = TextEditingController(text: record.buildingName);
    final floorController = TextEditingController(text: record.floorName);

    String? errorMessage;

    context.showModal((context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return AppModal(
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'View/Edit Record',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
            content: SingleChildScrollView(
              child: Column(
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
                  LabeledTextInput(
                    label: 'Customer Name',
                    controller: customerController,
                    hintText: 'Enter customer name',
                  ),
                  const SizedBox(height: 10),
                  LabeledTextInput(
                    label: 'Building Name',
                    controller: buildingController,
                    hintText: 'Enter building name',
                  ),
                  const SizedBox(height: 10),
                  LabeledTextInput(
                    label: 'Floor Name',
                    controller: floorController,
                    hintText: 'Enter floor name',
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
                            final customerName = customerController.text.trim();
                            final buildingName = buildingController.text.trim();
                            final floorName = floorController.text.trim();

                            // Validate inputs
                            if (customerName.isEmpty ||
                                buildingName.isEmpty ||
                                floorName.isEmpty) {
                              setModalState(() {
                                errorMessage = "All fields are required. Please fill them out.";
                              });
                              return;
                            }

                            // Check for duplicates (excluding current record)
                            final isDuplicate = recordsBox.values.toList().asMap().entries.any(
                                    (entry) =>
                                entry.key != index && // Exclude current record
                                    entry.value.customerName == customerName &&
                                    entry.value.buildingName == buildingName &&
                                    entry.value.floorName == floorName
                            );

                            if (isDuplicate) {
                              setModalState(() {
                                errorMessage = "A record with the same details already exists.";
                              });
                              return;
                            }

                            // Clear any previous error message
                            setModalState(() {
                              errorMessage = null;
                            });

                            try {
                              // Update the existing record with new values but keep the sensors
                              final updatedRecord = Record(
                                customerName: customerName,
                                buildingName: buildingName,
                                floorName: floorName,
                                sensors: record.sensors, // Keep existing sensors
                              );

                              await recordsBox.putAt(index, updatedRecord);
                              await recordsBox.flush();

                              setState(() {}); // Refresh the records list

                              Navigator.pop(context);

                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Record updated successfully'),
                                    backgroundColor: Colors.green,
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            } catch (e) {
                              setModalState(() {
                                errorMessage = "Error updating record: ${e.toString()}";
                              });
                            }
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
                              Text('Update'),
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
            ),
          );
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final records = recordsBox.values.toList();

    return Scaffold(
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
            title: const Text(
              "Records",
              style: TextStyle(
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
                  onPressed: _showCreateRecordDialog,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    "New Record",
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
        child: records.isEmpty
            ? Center(
                child: Text(
                  "No records found.\nCreate a new record to get started.",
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
                    inside: const BorderSide(color: Color(0xFFE0E0E0)),
                  ),
                  columnWidths: const {
                    0: FixedColumnWidth(50),
                    1: FixedColumnWidth(140),
                    3: FlexColumnWidth(),
                    4: FlexColumnWidth(),
                    5: FlexColumnWidth(),
                    6: FixedColumnWidth(50),
                  },
                  children: [
                    TableRow(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                      ),
                      children: const [
                        _TableHeaderCell("Sl. No."),
                        _TableHeaderCell("Record Name"),
                        _TableHeaderCell("View"),
                        _TableHeaderCell("Edit"),
                        _TableHeaderCell("Delete"),
                        _TableHeaderCell("Share"),
                      ],
                    ),
                    for (int i = 0; i < records.length; i++)
                      TableRow(
                        children: [
                          _TableCell(text: "${i + 1}"),
                          _TableCell(
                            text:
                                "${records[i].customerName} - ${records[i].buildingName}",
                          ),
                          _IconCell(
                            icon: Icons.visibility,
                            color: Colors.green,
                            onTap: () => _editRecord(i),
                          ),
                          _IconCell(
                            icon: Icons.edit,
                            color: Colors.blue,
                            onTap: () => _showViewEditRecordDialog(i),
                          ),
                          _IconCell(
                            icon: Icons.delete,
                            color: Colors.red,
                            onTap: () async {
                              // Show confirmation dialog before deleting
                              final shouldDelete = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Delete Record'),
                                  content: Text(
                                    'Are you sure you want to delete "${records[i].customerName} - ${records[i].buildingName}"?\n\nThis action cannot be undone.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.red,
                                      ),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              );

                              if (shouldDelete == true) {
                                try {
                                  await recordsBox.deleteAt(i);
                                  await recordsBox
                                      .flush(); // Force immediate write
                                  setState(() {});

                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Record deleted successfully',
                                        ),
                                        backgroundColor: Colors.green,
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Error deleting record: ${e.toString()}',
                                        ),
                                        backgroundColor: Colors.red,
                                        duration: const Duration(seconds: 3),
                                      ),
                                    );
                                  }
                                }
                              }
                            },
                          ),
                          _IconCell(
                            icon: Icons.share,
                            color: Colors.green,
                            onTap: () => _shareRecordAsCSV(i),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _TableHeaderCell extends StatelessWidget {
  final String text;

  const _TableHeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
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
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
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
