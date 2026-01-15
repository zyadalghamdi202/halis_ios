// lib/presentation/web/schedule/web_schedule_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class WebScheduleScreen extends StatelessWidget {
  const WebScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Schedule'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/web/dashboard'),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.schedule, size: 64),
            SizedBox(height: 16),
            Text('Doctor Schedule Management - Coming Soon'),
          ],
        ),
      ),
    );
  }
}