import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:math';

class LiveSessionScreen extends StatefulWidget {
  final String sessionId;
  final String pinCode; // Re-add the static pinCode

  const LiveSessionScreen({
    super.key,
    required this.sessionId,
    required this.pinCode, // Accept the static pinCode
  });

  @override
  State<LiveSessionScreen> createState() => _LiveSessionScreenState();
}

class _LiveSessionScreenState extends State<LiveSessionScreen> {
  Timer? _timer;
  String _dynamicQrValue = "------"; // State variable for QR data
  bool _isFirstLoad = true;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _closeSession();
    super.dispose();
  }

  Future<void> _closeSession() async {
    // Closes the session when the teacher leaves
    try {
      await FirebaseFirestore.instance
          .collection('sessions')
          .doc(widget.sessionId)
          .update({'isOpen': false});
    } catch (e) {
      print("Error closing session: $e");
    }
  }

  void _startTimer() {
    // Update the QR value every 10 seconds
    _timer = Timer.periodic(Duration(seconds: 10), (timer) {
      _updateQrValue();
    });
    _updateQrValue(); // Run it once immediately
  }

  // This function only updates the QR value
  Future<void> _updateQrValue() async {
    final String newQrValue = (100000 + Random().nextInt(900000)).toString();

    try {
      await FirebaseFirestore.instance
          .collection('sessions')
          .doc(widget.sessionId)
          .update({
        'dynamicQrValue': newQrValue, // Update the dynamic value in Firestore
      });

      setState(() {
        _dynamicQrValue = newQrValue; // Update the UI
        _isFirstLoad = false;
      });
    } catch (e) {
      print("Error updating QR Value: $e");
    }
  }

  // This is the function to generate and save the PDF
  Future<void> _generatePdf(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Generating report...')),
    );

    final QuerySnapshot attendanceRecords = await FirebaseFirestore.instance
        .collection('attendance_records')
        .where('sessionId', isEqualTo: widget.sessionId)
        .orderBy('studentName', descending: false) // Sort by name
        .get();

    final List<DocumentSnapshot> records = attendanceRecords.docs;

    if (records.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No students have attended yet.')),
      );
      return;
    }

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          final List<pw.Widget> studentWidgets = records.map((doc) {
            final String studentName = doc.get('studentName') ?? 'Unknown';
            final Timestamp timestamp = doc.get('timestamp') as Timestamp? ?? Timestamp.now();
            final String timeString = timestamp.toDate().toLocal().toString().substring(11, 16);

            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 5),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(studentName, style: pw.TextStyle(fontSize: 16)),
                  pw.Text(timeString, style: pw.TextStyle(fontSize: 16)),
                ],
              ),
            );
          }).toList();

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Attendance Report',
                  style: pw.TextStyle(
                      fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 10),
              pw.Text('Session ID: ${widget.sessionId}'),
              pw.Text('Date: ${DateTime.now().toLocal().toString().substring(0, 10)}'),
              pw.SizedBox(height: 20),
              pw.Divider(),
              pw.SizedBox(height: 10),
              pw.Header(
                  level: 3,
                  child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Student Name', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        pw.Text('Time', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      ]
                  )
              ),
              ...studentWidgets,
            ],
          );
        },
      ),
    );

    try {
      final Directory directory = await getApplicationDocumentsDirectory();
      final String path = '${directory.path}/attendance_report_${widget.sessionId.substring(0, 5)}.pdf';
      final File file = File(path);
      await file.writeAsBytes(await pdf.save());

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report saved to $path')),
      );
      await OpenFile.open(path);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving PDF: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Live Session'),
        backgroundColor: Colors.orangeAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // QR code shows the DYNAMIC value
            _isFirstLoad
                ? Center(child: CircularProgressIndicator())
                : QrImageView(
              data: _dynamicQrValue, // This changes
              version: QrVersions.auto,
              size: 200.0,
            ),
            SizedBox(height: 20),
            Text(
              'Or Enter PIN:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, color: Colors.grey[700]),
            ),
            SizedBox(height: 10),
            // Text shows the STATIC pin
            Text(
              widget.pinCode, // This does NOT change
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                letterSpacing: 8,
              ),
            ),
            SizedBox(height: 20),
            Divider(),

            // Download Button
            ElevatedButton.icon(
              icon: Icon(Icons.download),
              label: Text('Download Report'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                _generatePdf(context);
              },
            ),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10.0),
              child: Text(
                'Live Attendance',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            // The live list is unchanged
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('attendance_records')
                    .where('sessionId', isEqualTo: widget.sessionId)
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.hasError) {
                    return Center(child: Text('Error loading data.'));

                  }
                  final records = snapshot.data!.docs;
                  if (records.isEmpty) {
                    return Center(
                      child: Text('No students have marked attendance yet.'),
                    );
                  }
                  return ListView.builder(
                    itemCount: records.length,
                    itemBuilder: (context, index) {
                      final record = records[index];
                      final String studentName =
                          record.get('studentName') ?? 'Unknown Student';
                      final timestamp = record.get('timestamp') as Timestamp?;
                      final timeString = timestamp != null
                          ? timestamp.toDate().toLocal().toString().substring(11, 16)
                          : 'No time';

                      return ListTile(
                        leading: CircleAvatar(
                          child: Text((index + 1).toString()),
                        ),
                        title: Text(
                          studentName,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('Marked at: $timeString'),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}