import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'package:qrollcall/screens/live_session_screen.dart';

class SessionPage extends StatefulWidget {
  const SessionPage({super.key});

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  bool _pageIsLoading = false;

  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _classController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _timeSlotController = TextEditingController();
  final TextEditingController _academicYearController = TextEditingController();

  Future<void> _showSessionDialog() async {
    bool _dialogIsLoading = false;

    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('New Session Details'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(controller: _subjectController, decoration: InputDecoration(labelText: 'Subject')),
                    TextField(controller: _classController, decoration: InputDecoration(labelText: 'Class (e.g., SY Comp)')),
                    TextField(controller: _departmentController, decoration: InputDecoration(labelText: 'Department')),
                    TextField(controller: _timeSlotController, decoration: InputDecoration(labelText: 'Time Slot (e.g., 10-11 AM)')),
                    TextField(controller: _academicYearController, decoration: InputDecoration(labelText: 'Academic Year (e.g., 2025-26)')),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('Cancel'),
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                ),
                _dialogIsLoading
                    ? Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(),
                )
                    : TextButton(
                  child: Text('Start'),
                  onPressed: () {
                    _startNewSession(
                      dialogContext,
                          (isLoading) {
                        setDialogState(() {
                          _dialogIsLoading = isLoading;
                        });
                      },
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _startNewSession(
      BuildContext dialogContext,
      void Function(bool) updateLoading,
      ) async {
    updateLoading(true);

    try {
      final String teacherUid = FirebaseAuth.instance.currentUser!.uid;

      // 1. We create the static 4-digit PIN
      final String pinCode = (1000 + Random().nextInt(9000)).toString();

      final DocumentReference sessionRef =
      await FirebaseFirestore.instance.collection('sessions').add({
        'teacherId': teacherUid,
        'createdAt': FieldValue.serverTimestamp(),
        'isOpen': true,
        'sessionDate': Timestamp.now(),
        // 2. Add the static PIN
        'pinCode': pinCode,
        // 3. Add a placeholder for the dynamic QR
        'dynamicQrValue': '------',
        // --- (Other fields) ---
        'subject': _subjectController.text,
        'class': _classController.text,
        'department': _departmentController.text,
        'timeSlot': _timeSlotController.text,
        'academicYear': _academicYearController.text,
      });

      final String sessionId = sessionRef.id;

      _subjectController.clear();
      _classController.clear();
      _departmentController.clear();
      _timeSlotController.clear();
      _academicYearController.clear();

      Navigator.of(dialogContext).pop();

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LiveSessionScreen(
              sessionId: sessionId,
              // 4. Pass the static PIN to the next screen
              pinCode: pinCode,
            ),
          ),
        );
      }
    } catch (e) {
      updateLoading(false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start session: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _pageIsLoading
          ? CircularProgressIndicator()
          : ElevatedButton(
        onPressed: _showSessionDialog,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orangeAccent,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
          textStyle: TextStyle(fontSize: 18),
        ),
        child: Text('Start New Session'),
      ),
    );
  }
}