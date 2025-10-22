import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:qrollcall/screens/login_screen.dart';
import 'package:qrollcall/screens/session_page.dart';
import 'package:qrollcall/screens/reports_page.dart';
// We will create these two pages in the next steps
// import 'package:qrollcall/screens/session_page.dart';
// import 'package:qrollcall/screens/reports_page.dart';

class TeacherHubScreen extends StatefulWidget {
  const TeacherHubScreen({super.key});

  @override
  State<TeacherHubScreen> createState() => _TeacherHubScreenState();
}

class _TeacherHubScreenState extends State<TeacherHubScreen> {
  int _selectedIndex = 0; // Tracks which tab is active

  // These are the pages our tabs will show.
  // We'll add the real pages in the next step.
  static const List<Widget> _widgetOptions = <Widget>[
    SessionPage(),
    ReportsPage(),
    // This is a placeholder for SessionPage
    Center(
      child: Text('Session Page will go here'),
    ),
    // This is a placeholder for ReportsPage
    Center(
      child: Text('Reports Page will go here'),
    ),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedIndex == 0 ? 'Start Session' : 'View Reports'),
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
      // The body now shows the selected page from our list
      body: _widgetOptions.elementAt(_selectedIndex),

      // This is the new bottom navigation bar
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Session',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.orangeAccent,
        onTap: _onItemTapped,
      ),
    );
  }
}