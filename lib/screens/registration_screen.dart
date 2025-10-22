import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qrollcall/screens/student_dashboard.dart'; // Import the dashboard

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  // Controllers for all the input fields
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _rollNoController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _standardController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();

  // A variable to keep track of the loading state
  bool _isLoading = false;

  // This is the main registration function
  Future<void> _registerUser() async {
    // Show a loading circle
    setState(() {
      _isLoading = true;
    });

    // Hide the keyboard
    FocusManager.instance.primaryFocus?.unfocus();

    // Get text from controllers and remove whitespace
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final rollNo = _rollNoController.text.trim();
    final phone = _phoneController.text.trim();
    final standard = _standardController.text.trim();
    final department = _departmentController.text.trim();

    // Basic validation
    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        rollNo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Please fill all required fields (Name, Email, Password, Roll No).')),
      );
      setState(() {
        _isLoading = false; // Hide loading circle
      });
      return; // Stop the function
    }

    try {
      // Step 1: Create the user in Firebase Authentication
      final UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      // Step 2: Save the additional user details in Cloud Firestore
      if (userCredential.user != null) {
        String uid = userCredential.user!.uid;
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'uid': uid,
          'name': name,
          'email': email,
          'rollNo': rollNo,
          'phone': phone,
          'standard': standard,
          'department': department,
          'role': 'student', // Assign the 'student' role
        });

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ Registration Successful!')),
        );

        // Step 3: Navigate to the Student Dashboard
        if (mounted) {
          // 'mounted' checks if the widget is still on the screen
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const StudentDashboard()),
                (route) => false, // This removes all previous screens
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      // Handle Firebase-specific errors
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Error: ${e.message}')),
      );
    } catch (e) {
      // Handle any other general errors
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An unexpected error occurred: $e')),
      );
    }

    // Hide the loading circle once done
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Register as a Student'),
        backgroundColor: Colors.deepPurple,
      ),
      // Use a SingleChildScrollView to prevent UI overflow
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 20),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(labelText: 'Full Name'),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _rollNoController,
                decoration: InputDecoration(labelText: 'Roll Number'),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _standardController,
                decoration: InputDecoration(labelText: 'Standard (e.g., SY, TY)'),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _departmentController,
                decoration: InputDecoration(labelText: 'Department (e.g., Comp Sci)'),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: 'Phone Number'),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: 'Email'),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(labelText: 'Password'),
              ),
              SizedBox(height: 24),
              // Show a loading indicator OR the button
              _isLoading
                  ? Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                onPressed: _registerUser, // Call the function
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white, // Text color
                  padding: EdgeInsets.symmetric(vertical: 16),
                  textStyle: TextStyle(fontSize: 16),
                ),
                child: Text('Register'),
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}