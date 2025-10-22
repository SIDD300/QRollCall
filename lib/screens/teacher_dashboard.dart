import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Add this for database
import 'dart:math'; // Add this for generating the PIN
import 'package:qrollcall/screens/live_session_screen.dart';
import 'package:qrollcall/screens/login_screen.dart';

// Convert to a StatefulWidget to manage a loading state
class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  bool _isLoading = false; // Variable to track loading

  // Function to create a new session
  Future<void> _startNewSession() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Get current teacher's UID
      final String teacherUid = FirebaseAuth.instance.currentUser!.uid;

      // 2. Generate a random 4-digit PIN
      final String pinCode = (1000 + Random().nextInt(9000)).toString();

      // 3. Create a new session document in Firestore
      final DocumentReference sessionRef =
      await FirebaseFirestore.instance.collection('sessions').add({
        'teacherId': teacherUid,
        'createdAt': FieldValue.serverTimestamp(), // Uses the server's time
        'pinCode': pinCode,
        'isOpen': true, // We can use this later to automatically close sessions
      });

      // 4. Get the unique ID of the new document
      final String sessionId = sessionRef.id;

      // 5. Navigate to the LiveSessionScreen, passing the new data
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LiveSessionScreen(
              sessionId: sessionId,
              pinCode: pinCode,
            ),
          ),
        );
      }
    } catch (e) {
      // Handle any errors
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start session: $e')),
      );
    }

    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Teacher Dashboard'),
        backgroundColor: Colors.orangeAccent,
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
      body: Center(
        // Show a loading circle or the button
        child: _isLoading
            ? CircularProgressIndicator()
            : ElevatedButton(
          onPressed: _startNewSession, // Call our new function
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orangeAccent,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
            textStyle: TextStyle(fontSize: 18),
          ),
          child: Text('Start New Session'),
        ),
      ),
    );
  }
}