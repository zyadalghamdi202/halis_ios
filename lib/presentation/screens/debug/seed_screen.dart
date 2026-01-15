// lib/presentation/screens/debug/seed_screen.dart
import 'package:flutter/material.dart';
import '../../../core/utils/seed_database.dart';
import '../../../core/constants/app_colors.dart';

/// Debug screen to populate database with sample data
/// Add this to your routes temporarily, then remove after seeding
class SeedScreen extends StatefulWidget {
  const SeedScreen({super.key});

  @override
  State<SeedScreen> createState() => _SeedScreenState();
}

class _SeedScreenState extends State<SeedScreen> {
  bool _isSeeding = false;
  String _statusMessage = 'Ready to seed database';
  List<String> _logs = [];

  Future<void> _seedDatabase() async {
    setState(() {
      _isSeeding = true;
      _statusMessage = 'Seeding database...';
      _logs.clear();
    });

    try {
      final seeder = DatabaseSeeder();
      
      // Capture logs
      _addLog('🌱 Starting database seeding...');
      
      await seeder.seedDatabase();
      
      setState(() {
        _statusMessage = '✅ Database seeded successfully!';
        _addLog('');
        _addLog('🎉 SEEDING COMPLETE!');
        _addLog('');
        _addLog('📝 You can now login with:');
        _addLog('   Patients: patient1@halis.com to patient5@halis.com');
        _addLog('   Doctors: doctor1@halis.com to doctor5@halis.com');
        _addLog('   Password: password123');
        _addLog('');
        _addLog('💡 Tip: Login as patient1@halis.com to see appointments and lab results');
      });
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Error: ${e.toString()}';
        _addLog('');
        _addLog('❌ ERROR: $e');
        _addLog('');
        _addLog('Common issues:');
        _addLog('1. Make sure Firebase is initialized in main.dart');
        _addLog('2. Check your internet connection');
        _addLog('3. Verify Firebase project is set up correctly');
      });
    } finally {
      setState(() {
        _isSeeding = false;
      });
    }
  }

  void _addLog(String message) {
    setState(() {
      _logs.add(message);
    });
  }

  Future<void> _clearDatabase() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Clear Database?'),
        content: const Text(
          'This will delete ALL data in your database. '
          'This action cannot be undone. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Yes, Clear Everything'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _isSeeding = true;
        _statusMessage = 'Clearing database...';
        _logs.clear();
      });

      try {
        _addLog('🗑️ Clearing database...');
        
        // Note: Deleting collections requires batched operations
        // This is a simplified version - in production, use cloud functions
        _addLog('⚠️ Note: Complete deletion requires Firebase Admin SDK');
        _addLog('For now, manually delete collections from Firebase Console');
        _addLog('Go to: Firebase Console → Firestore Database → Delete collections');
        
        setState(() {
          _statusMessage = 'Please manually clear collections from Firebase Console';
        });
      } catch (e) {
        setState(() {
          _statusMessage = 'Error: ${e.toString()}';
        });
      } finally {
        setState(() {
          _isSeeding = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Database Seeder',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _getStatusColor(),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    _getStatusIcon(),
                    size: 48,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _statusMessage,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Instructions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.inputBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Text(
                        'What will be created:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildBulletPoint('10 user accounts (5 patients + 5 doctors)'),
                  _buildBulletPoint('5 doctor profiles with specializations'),
                  _buildBulletPoint('Appointment slots for next 14 days'),
                  _buildBulletPoint('10 sample appointments (past, present, future)'),
                  _buildBulletPoint('10 lab test results (various types)'),
                  const SizedBox(height: 12),
                  Text(
                    '⚠️ Run this only once! Running multiple times will create duplicate data.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Seed Button
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _isSeeding ? null : _seedDatabase,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.inputBackground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSeeding
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Seeding...',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      )
                    : const Text(
                        '🌱 Seed Database',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 12),

            // Clear Button
            SizedBox(
              height: 54,
              child: OutlinedButton(
                onPressed: _isSeeding ? null : _clearDatabase,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  '🗑️ Clear Database',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Logs
            if (_logs.isNotEmpty) ...[
              const Text(
                'Logs:',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListView.builder(
                    itemCount: _logs.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          _logs[index],
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Colors.greenAccent,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor() {
    if (_statusMessage.contains('Error') || _statusMessage.contains('❌')) {
      return AppColors.error;
    } else if (_statusMessage.contains('success') || _statusMessage.contains('✅')) {
      return AppColors.success;
    } else if (_isSeeding) {
      return AppColors.warning;
    }
    return AppColors.primary;
  }

  IconData _getStatusIcon() {
    if (_statusMessage.contains('Error') || _statusMessage.contains('❌')) {
      return Icons.error_outline;
    } else if (_statusMessage.contains('success') || _statusMessage.contains('✅')) {
      return Icons.check_circle_outline;
    } else if (_isSeeding) {
      return Icons.hourglass_empty;
    }
    return Icons.cloud_upload_outlined;
  }
}