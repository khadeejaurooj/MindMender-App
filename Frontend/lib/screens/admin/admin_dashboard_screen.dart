import 'package:flutter/material.dart';
import 'system_monitoring_screen.dart';
import 'recommendation_management_screen.dart';
import 'emergency_management_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  final String username;
  final String email;
  final String baseUrl;

  const AdminDashboardScreen({
    Key? key,
    required this.username,
    required this.email,
    required this.baseUrl,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) {
          Navigator.pushReplacementNamed(context, '/');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          automaticallyImplyLeading: false,
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.monitor_heart),
                label: const Text('System Monitoring'),
                onPressed: () {
                  Navigator.pushNamed(context, '/system-monitoring');
                },
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.recommend),
                label: const Text('Manage Recommendations'),
                onPressed: () {
                  Navigator.pushNamed(context, '/manage-recommendations');
                },
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.emergency),
                label: const Text('Manage Emergency Features'),
                onPressed: () {
                  Navigator.pushNamed(context, '/manage-emergency');
                },
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
