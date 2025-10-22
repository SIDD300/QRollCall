import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qrollcall/screens/registration_screen.dart';
import 'package:qrollcall/screens/student_dashboard.dart';
import 'package:qrollcall/screens/teacher_hub_screen.dart'; // IMPORT THE NEW HUB

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controllers to manage the text inside the TextFields
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // New variable to track loading state
  bool _isLoading = false;

  // This is the main login function
  Future<void> _loginUser() async {
    // 1. Show loading circle and hide keyboard
    setState(() {
      _isLoading = true;
    });
    FocusManager.instance.primaryFocus?.unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    // 2. Basic validation
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter both email and password.')),
      );
      setState(() {
        _isLoading = false; // Hide loading circle
      });
      return; // Stop the function
    }

    try {
      // 3. Sign in the user with Authentication
      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      // 4. Check if login was successful
      if (userCredential.user != null) {
        String uid = userCredential.user!.uid;

        // 5. Fetch the user's document from Firestore
        final DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();

        // 6. Check if the document exists and get the 'role'
        if (userDoc.exists) {
          final String role = userDoc.get('role');

          // 7. Navigate based on the role
          if (mounted) {
            if (role == 'student') {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const StudentDashboard()),
                    (route) => false,
              );
            } else if (role == 'teacher') {
              // --- THIS IS THE CHANGED LINE ---
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                    builder: (context) => const TeacherHubScreen()),
                    (route) => false,
              );
              // ---------------------------------
            } else {
              // Handle unknown role
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error: Unknown user role.')),
              );
              setState(() {
                _isLoading = false;
              });
            }
          }
        } else {
          // Handle case where user exists in Auth but not Firestore
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: User data not found.')),
          );
          setState(() {
            _isLoading = false;
          });
        }
      }
    } on FirebaseAuthException catch (e) {
      // 8. Show specific error messages (e.g., wrong password)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Error: ${e.message}')),
      );
      setState(() {
        _isLoading = false; // Hide loading circle on error
      });
    } catch (e) {
      // Handle any other errors
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An unexpected error occurred.')),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('QRollCall - Login'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Email input field
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email),
              ),
            ),
            SizedBox(height: 12),

            // Password input field
            TextField(
              controller: _passwordController,
              obscureText: true, // Hides password characters
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: Icon(Icons.lock),
              ),
            ),
            SizedBox(height: 24),

            // 9. Updated UI to show loading circle or button
            _isLoading
                ? Center(child: CircularProgressIndicator())
                : ElevatedButton(
              onPressed: _loginUser, // Call the login function
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
                textStyle: TextStyle(fontSize: 16),
              ),
              child: Text('Login'),
            ),
            SizedBox(height: 12),

            // 10. Hide "Register" button while loading
            _isLoading
                ? Container() // Show nothing
                : TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => RegistrationScreen()),
                );
              },
              child: Text('Don\'t have an account? Register'),
            )
          ],
        ),
      ),
    );
  }
}