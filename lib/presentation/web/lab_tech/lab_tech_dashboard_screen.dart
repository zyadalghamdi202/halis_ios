// lib/presentation/web/lab_tech/lab_tech_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../widgets/web_sidebar.dart';
import '../widgets/web_app_bar.dart';

class LabTechDashboardScreen extends StatefulWidget {
  const LabTechDashboardScreen({super.key});

  @override
  State<LabTechDashboardScreen> createState() => _LabTechDashboardScreenState();
}

class _LabTechDashboardScreenState extends State<LabTechDashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  String _technicianName = '';
  Map<String, int> _stats = {
    'pending': 0,
    'processing': 0,
    'completed_today': 0,
    'total': 0,
  };

  @override
  void initState() {
    super.initState();
    _fetchTechnicianInfo();
    _fetchStats();
  }

  Future<void> _fetchTechnicianInfo() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          setState(() {
            _technicianName = userDoc.data()?['fullName'] ?? 'Lab Technician';
          });
        }
      }
    } catch (e) {
      print('Error fetching technician info: $e');
    }
  }

  Future<void> _fetchStats() async {
    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

      // Get all lab results
      final allResults = await _firestore
          .collection('patientLabResults')
          .get();

      int pending = 0;
      int processing = 0;
      int completedToday = 0;
      int total = allResults.docs.length;

      for (var doc in allResults.docs) {
        final data = doc.data();
        final status = data['status'] as String?;
        
        if (status == 'requested' || status == 'scheduled') {
          pending++;
        } else if (status == 'processing') {
          processing++;
        } else if (status == 'completed') {
          final completedDate = (data['completedDate'] as Timestamp?)?.toDate();
          if (completedDate != null &&
              completedDate.isAfter(todayStart) &&
              completedDate.isBefore(todayEnd)) {
            completedToday++;
          }
        }
      }

      setState(() {
        _stats = {
          'pending': pending,
          'processing': processing,
          'completed_today': completedToday,
          'total': total,
        };
      });
    } catch (e) {
      print('Error fetching stats: $e');
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'processing':
        return Colors.orange;
      case 'requested':
      case 'scheduled':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Future<void> _logout() async {
    try {
      await _auth.signOut();
      if (mounted) {
        context.go('/web/auth');
      }
    } catch (e) {
      print('Error logging out: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error logging out: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          WebSidebar(
            userRole: 'lab_technician',
            userName: _technicianName,
            currentRoute: '/web/lab-tech/dashboard',
          ),
          Expanded(
            child: Column(
              children: [
                WebAppBar(
                  title: 'Lab Technician Dashboard',
                  onLogout: _logout,
                  isOnDashboard: true,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Welcome Section
                        Text(
                          'Welcome back, $_technicianName',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Today is ${DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now())}',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Stats Cards
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                title: 'Pending Tests',
                                value: _stats['pending'].toString(),
                                icon: Icons.pending_actions,
                                color: Colors.blue,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildStatCard(
                                title: 'In Progress',
                                value: _stats['processing'].toString(),
                                icon: Icons.hourglass_empty,
                                color: Colors.orange,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildStatCard(
                                title: 'Completed Today',
                                value: _stats['completed_today'].toString(),
                                icon: Icons.check_circle,
                                color: Colors.green,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildStatCard(
                                title: 'Total Tests',
                                value: _stats['total'].toString(),
                                icon: Icons.science,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // Recent Tests Requiring Attention
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Tests Requiring Attention',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => context.go('/web/lab-tech/tests'),
                              icon: const Icon(Icons.arrow_forward),
                              label: const Text('View All Tests'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        StreamBuilder<QuerySnapshot>(
                          stream: _firestore
                              .collection('patientLabResults')
                              .where('status', whereIn: ['requested', 'scheduled', 'processing'])
                              .orderBy('scheduledDate')
                              .limit(10)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            if (snapshot.hasError) {
                              return Center(child: Text('Error: ${snapshot.error}'));
                            }

                            final tests = snapshot.data?.docs ?? [];

                            if (tests.isEmpty) {
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Center(
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.check_circle_outline,
                                          size: 64,
                                          color: Colors.green,
                                        ),
                                        const SizedBox(height: 16),
                                        const Text(
                                          'All caught up! No pending tests.',
                                          style: TextStyle(fontSize: 16),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }

                            return Column(
                              children: tests.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final status = data['status'] as String;
                                final testName = data['testName'] as String;
                                final patientName = data['patientName'] as String;
                                final scheduledDate = (data['scheduledDate'] as Timestamp).toDate();

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: ListTile(
                                    leading: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(status).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.science,
                                        color: _getStatusColor(status),
                                      ),
                                    ),
                                    title: Text(
                                      testName,
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text(
                                      'Patient: $patientName\nScheduled: ${DateFormat('MMM d, yyyy').format(scheduledDate)}',
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _getStatusColor(status),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            status.toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        if (status != 'completed')
                                          ElevatedButton(
                                            onPressed: () {
                                              context.go('/web/lab-tech/result-entry/${doc.id}');
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColors.primary,
                                            ),
                                            child: const Text(
                                              'Enter Results',
                                              style: TextStyle(color: Colors.white),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 32),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}