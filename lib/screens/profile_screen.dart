import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 32),
            // Avatar
            CircleAvatar(
              radius: 50,
              backgroundColor: Colors.blue.shade100,
              child: const Icon(Icons.person, size: 60, color: Colors.blueAccent),
            ),
            const SizedBox(height: 16),
            const Text(
              'Guest User',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Text(
              'guest@newshub.com',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 32),
            // Settings List
            _buildMenuItem(Icons.notifications_outlined, 'Notifications'),
            _buildMenuItem(Icons.language, 'Language'),
            _buildMenuItem(Icons.dark_mode_outlined, 'Dark Mode'),
            _buildMenuItem(Icons.privacy_tip_outlined, 'Privacy Policy'),
            _buildMenuItem(Icons.info_outline, 'About'),
            _buildMenuItem(Icons.logout, 'Logout', isDestructive: true),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title,
      {bool isDestructive = false}) {
    return ListTile(
      leading: Icon(icon, color: isDestructive ? Colors.red : Colors.blueAccent),
      title: Text(
        title,
        style: TextStyle(
          color: isDestructive ? Colors.red : Colors.black87,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing:
          isDestructive ? null : const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: () {},
    );
  }
}