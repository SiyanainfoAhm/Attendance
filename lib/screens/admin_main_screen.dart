import 'package:flutter/material.dart';
import 'admin_home_screen.dart';
import 'users_screen.dart';
import '../widgets/admin_bottom_nav_bar.dart';

class AdminMainScreen extends StatefulWidget {
  const AdminMainScreen({super.key});

  @override
  State<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  AdminNavItem _currentNavItem = AdminNavItem.home;

  void _onNavItemTapped(AdminNavItem item) {
    setState(() {
      _currentNavItem = item;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentNavItem.index,
        children: const [
          AdminHomeScreen(),
          UsersScreen(),
        ],
      ),
      bottomNavigationBar: AdminBottomNavBar(
        currentItem: _currentNavItem,
        onTap: _onNavItemTapped,
      ),
    );
  }
}

