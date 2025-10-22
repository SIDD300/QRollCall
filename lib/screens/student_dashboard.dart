import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qrollcall/screens/login_screen.dart';
import 'package:qrollcall/screens/scanner_screen.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  // --- PIN DIALOG FUNCTION (from Module 8) ---
  Future<void> _showPinDialog() async {
    final TextEditingController pinController = TextEditingController();
    bool isLoading = false;

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Enter Session PIN'),
              content: TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(
                  hintText: "4-digit PIN",
                  counterText: "",
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: const Text('Cancel'),
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                ),
                isLoading
                    ? CircularProgressIndicator()
                    : TextButton(
                  child: const Text('Submit'),
                  onPressed: () async {
                    setDialogState(() {
                      isLoading = true;
                    });

                    final String pin = pinController.text.trim();
                    if (pin.length != 4) {
                      _showError('PIN must be 4 digits.');
                      setDialogState(() {
                        isLoading = false;
                      });
                      return;
                    }

                    try {
                      final QuerySnapshot sessionQuery = await FirebaseFirestore
                          .instance
                          .collection('sessions')
                          .where('pinCode', isEqualTo: pin)
                          .where('isOpen', isEqualTo: true)
                          .limit(1)
                          .get();

                      if (sessionQuery.docs.isEmpty) {
                        _showError('Invalid or expired PIN.');
                        setDialogState(() {
                          isLoading = false;
                        });
                        return;
                      }

                      final String sessionId = sessionQuery.docs.first.id;
                      final String studentUid =
                          FirebaseAuth.instance.currentUser!.uid;

                      final DocumentSnapshot userDoc = await FirebaseFirestore
                          .instance
                          .collection('users')
                          .doc(studentUid)
                          .get();
                      final String studentName = userDoc.get('name');

                      final QuerySnapshot alreadyMarked =
                      await FirebaseFirestore.instance
                          .collection('attendance_records')
                          .where('sessionId', isEqualTo: sessionId)
                          .where('studentId', isEqualTo: studentUid)
                          .limit(1)
                          .get();

                      if (alreadyMarked.docs.isNotEmpty) {
                        _showError('You have already marked your attendance.');
                        setDialogState(() {
                          isLoading = false;
                        });
                        return;
                      }

                      await FirebaseFirestore.instance
                          .collection('attendance_records')
                          .add({
                        'sessionId': sessionId,
                        'studentId': studentUid,
                        'studentName': studentName,
                        'timestamp': FieldValue.serverTimestamp(),
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('✅ Attendance Marked!')),
                      );
                      Navigator.of(dialogContext).pop();
                    } catch (e) {
                      _showError('An error occurred: $e');
                      setDialogState(() {
                        isLoading = false;
                      });
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ $message')),
      );
    }
  }
  // --- END OF PIN DIALOG FUNCTION ---

  @override
  Widget build(BuildContext context) {
    final String studentUid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text('Student Dashboard'),
        backgroundColor: Colors.blueAccent,
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                      (route) => false,
                );
              }
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start, // Align to top
          crossAxisAlignment: CrossAxisAlignment.stretch, // Stretch horizontally
          children: [
            // --- NEW ATTENDANCE ANALYSIS WIDGET ---
            _buildAttendanceAnalysis(studentUid),

            SizedBox(height: 30),

            // --- EXISTING BUTTONS ---
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ScannerScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                textStyle: TextStyle(fontSize: 18),
              ),
              child: Text('Scan to Mark Attendance'),
            ),
            SizedBox(height: 20),
            TextButton(
              onPressed: _showPinDialog,
              child: Text(
                'Can\'t scan? Enter PIN instead',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- NEW WIDGET FUNCTION ---
  Widget _buildAttendanceAnalysis(String studentUid) {
    // This widget uses a FutureBuilder to fetch data once
    return FutureBuilder<QuerySnapshot>(
      // 1. Get all sessions
      future: FirebaseFirestore.instance.collection('sessions').get(),
      builder: (context, sessionSnapshot) {
        if (!sessionSnapshot.hasData) {
          return Card(child: ListTile(title: Text('Loading attendance...')));
        }

        // 2. Get all attendance records for this student
        return FutureBuilder<QuerySnapshot>(
          future: FirebaseFirestore.instance
              .collection('attendance_records')
              .where('studentId', isEqualTo: studentUid)
              .get(),
          builder: (context, recordSnapshot) {
            if (!recordSnapshot.hasData) {
              return Card(child: ListTile(title: Text('Loading records...')));
            }

            // --- ANALYSIS LOGIC ---
            final int totalSessions = sessionSnapshot.data!.docs.length;
            final int attendedSessions = recordSnapshot.data!.docs.length;

            double percentage = 0;
            if (totalSessions > 0) {
              percentage = (attendedSessions / totalSessions) * 100;
            }

            return Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      'Your Attendance',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 10),
                    Text(
                      '${percentage.toStringAsFixed(1)}%', // e.g., "80.0%"
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueAccent,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'You have attended $attendedSessions out of $totalSessions total sessions.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}