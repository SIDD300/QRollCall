import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = false;

  // This list will hold the final report data
  List<Map<String, dynamic>> _reportData = [];

  // Function to show the date picker
  Future<DateTime?> _pickDate(BuildContext context) async {
    return await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
  }

  // --- This is the main report generation function ---
  Future<void> _generateReport() async {
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select both a start and end date.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _reportData = []; // Clear previous report
    });

    try {
      final String teacherUid = FirebaseAuth.instance.currentUser!.uid;

      // 1. Fetch total lectures for this teacher in the date range
      final QuerySnapshot sessionSnapshot = await FirebaseFirestore.instance
          .collection('sessions')
          .where('teacherId', isEqualTo: teacherUid)
          .where('sessionDate', isGreaterThanOrEqualTo: _startDate)
          .where('sessionDate', isLessThanOrEqualTo: _endDate)
          .get();

      final int totalLectures = sessionSnapshot.docs.length;

      if (totalLectures == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No sessions found in this date range.')),
        );
        setState(() => _isLoading = false);
        return;
      }

      // Get a list of all session IDs
      final List<String> sessionIds = sessionSnapshot.docs.map((doc) => doc.id).toList();

      // 2. Fetch all students (in a real app, you'd filter by class/dept)
      final QuerySnapshot studentSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'student')
          .get();

      // 3. Fetch all attendance records for these sessions
      final QuerySnapshot recordSnapshot = await FirebaseFirestore.instance
          .collection('attendance_records')
          .where('sessionId', whereIn: sessionIds) // Very efficient query
          .get();

      // 4. Process the data
      List<Map<String, dynamic>> report = [];

      for (var studentDoc in studentSnapshot.docs) {
        final String studentId = studentDoc.id;
        final String studentName = studentDoc.get('name');
        final String studentRollNo = studentDoc.get('rollNo');

        // Count how many records this student has
        final int attendedCount = recordSnapshot.docs.where((record) {
          return record.get('studentId') == studentId;
        }).length;

        report.add({
          'name': studentName,
          'attended': attendedCount,
          'rollNo': studentRollNo,
        });
      }

      setState(() {
        _reportData = report;
        _isLoading = false;
      });

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating report: $e')),
      );
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // --- Date Picker UI ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                children: [
                  Text('From Date:', style: TextStyle(fontSize: 16)),
                  TextButton.icon(
                    icon: Icon(Icons.calendar_today),
                    label: Text(
                      _startDate == null
                          ? 'Select'
                          : _startDate.toString().substring(0, 10),
                    ),
                    onPressed: () async {
                      final date = await _pickDate(context);
                      if (date != null) setState(() => _startDate = date);
                    },
                  ),
                ],
              ),
              Column(
                children: [
                  Text('To Date:', style: TextStyle(fontSize: 16)),
                  TextButton.icon(
                    icon: Icon(Icons.calendar_today),
                    label: Text(
                      _endDate == null
                          ? 'Select'
                          : _endDate.toString().substring(0, 10),
                    ),
                    onPressed: () async {
                      final date = await _pickDate(context);
                      if (date != null) setState(() => _endDate = date);
                    },
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 20),

          // --- Generate Button ---
          _isLoading
              ? CircularProgressIndicator()
              : ElevatedButton.icon(
            icon: Icon(Icons.analytics),
            label: Text('Generate Report'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orangeAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: _generateReport,
          ),
          SizedBox(height: 20),
          Divider(),

          // --- Report Results List ---
          Expanded(
            child: _reportData.isEmpty
                ? Center(child: Text('No report generated.'))
                : ListView.builder(
              itemCount: _reportData.length,
              itemBuilder: (context, index) {
                final item = _reportData[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(item['attended'].toString()),
                    ),
                    title: Text(item['name']),
                    subtitle: Text(item['rollNo']),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}