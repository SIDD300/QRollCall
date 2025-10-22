import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool _isProcessing = false;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    // 1. Get the 6-digit dynamic value from the QR code
    final String? dynamicQrValue = capture.barcodes.first.rawValue;

    if (dynamicQrValue == null) {
      _showError('Invalid QR Code.');
      return;
    }

    try {
      // --- THIS IS THE NEW LOGIC ---
      // 2. Find the session that has this dynamic value
      final QuerySnapshot sessionQuery = await FirebaseFirestore.instance
          .collection('sessions')
          .where('dynamicQrValue', isEqualTo: dynamicQrValue)
          .where('isOpen', isEqualTo: true)
          .limit(1)
          .get();

      if (sessionQuery.docs.isEmpty) {
        _showError('Invalid or expired QR Code.');
        return;
      }

      // 3. Get the REAL sessionId from the document
      final String sessionId = sessionQuery.docs.first.id;
      // --- END OF NEW LOGIC ---

      // Get student details
      final String studentUid = FirebaseAuth.instance.currentUser!.uid;
      final DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(studentUid)
          .get();
      final String studentName = userDoc.get('name');

      // Check if already marked
      final QuerySnapshot alreadyMarked = await FirebaseFirestore.instance
          .collection('attendance_records')
          .where('sessionId', isEqualTo: sessionId)
          .where('studentId', isEqualTo: studentUid)
          .limit(1)
          .get();

      if (alreadyMarked.docs.isNotEmpty) {
        _showError('You have already marked your attendance.');
        return;
      }

      // 5. Create the attendance record
      await FirebaseFirestore.instance
          .collection('attendance_records')
          .add({
        'sessionId': sessionId, // Use the REAL sessionId
        'studentId': studentUid,
        'studentName': studentName,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Show success and pop back
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ Attendance Marked Successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      _showError('An error occurred: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ $message')),
      );
      // Allow scanning again after an error
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Scan QR Code')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: _onDetect,
          ),
          Container(
            decoration: BoxDecoration(
              color: Color.fromRGBO(0, 0, 0, 0.5),
            ),
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_isProcessing)
            Center(
              child: CircularProgressIndicator(
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }
}