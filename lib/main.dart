import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:qrollcall/screens/login_screen.dart'; // Import the login screen
import 'firebase_options.dart';

void main() async {
  // Ensure Flutter widgets are ready before Firebase
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QRollCall',
      debugShowCheckedModeBanner: false, // Hides the debug banner
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        // Define a consistent input border style for the whole app
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      // Set the LoginScreen as the home screen
      home: LoginScreen(),
    );
  }
}