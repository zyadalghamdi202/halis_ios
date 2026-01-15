// lib/presentation/web/admin/admin_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../widgets/web_sidebar.dart';
import '../widgets/web_app_bar.dart';
import '../admin/schedule_generator_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  String _adminName = '';
  String _adminLevel = '';
  Map<String, int> _stats = {
    'total_patients': 0,
    'total_doctors': 0,
    'total_lab_techs': 0,
    'total_appointments': 0,
    'pending_lab_tests': 0,
    'todays_appointments': 0,
  };

  @override
  void initState() {
    super.initState();
    _fetchAdminInfo();
    _fetchStats();
  }

  Future<void> _fetchAdminInfo() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          setState(() {
            _adminName = userDoc.data()?['fullName'] ?? 'Admin';
            _adminLevel = userDoc.data()?['adminLevel'] ?? 'admin';
          });
        }
      }
    } catch (e) {
      print('Error fetching admin info: $e');
    }
  }

  Future<void> _fetchStats() async {
    try {
      // Count users by role
      final usersSnapshot = await _firestore.collection('users').get();
      print('Total users fetched: ${usersSnapshot.docs.length}');
      int patients = 0, doctors = 0, labTechs = 0;
      
      for (var doc in usersSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final role = data['role'] as String?;
        print('User ${doc.id}: role = $role');
        if (role == 'patient') patients++;
        else if (role == 'doctor') doctors++;
        else if (role == 'lab_technician') labTechs++;
      }

      // Count appointments
      final appointmentsSnapshot = await _firestore.collection('appointments').get();
      print('Total appointments fetched: ${appointmentsSnapshot.docs.length}');
      final totalAppointments = appointmentsSnapshot.docs.length;

      // Count today's appointments
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
      
      int todaysAppointments = 0;
      for (var doc in appointmentsSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final appointmentDateField = data['appointmentDate'];
        if (appointmentDateField != null) {
          final date = (appointmentDateField as Timestamp).toDate();
          if (date.isAfter(todayStart) && date.isBefore(todayEnd)) {
            todaysAppointments++;
          }
        }
      }

      // Count pending lab tests
      final labTestsSnapshot = await _firestore
          .collection('patientLabResults')
          .where('status', whereIn: ['requested', 'scheduled', 'processing'])
          .get();
      print('Pending lab tests fetched: ${labTestsSnapshot.docs.length}');
      final pendingLabTests = labTestsSnapshot.docs.length;

      if (mounted) {
        setState(() {
          _stats = {
            'total_patients': patients,
            'total_doctors': doctors,
            'total_lab_techs': labTechs,
            'total_appointments': totalAppointments,
            'pending_lab_tests': pendingLabTests,
            'todays_appointments': todaysAppointments,
          };
        });
      }
      print('Stats updated: $_stats');
    } catch (e) {
      print('Error fetching stats: $e');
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
            userRole: 'admin',
            userName: _adminName,
            currentRoute: '/web/admin/dashboard',
          ),
          Expanded(
            child: Column(
              children: [
                WebAppBar(
                  title: 'Admin Dashboard',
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome back, $_adminName',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _adminLevel == 'super_admin'
                                        ? Colors.purple.shade100
                                        : Colors.blue.shade100,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _adminLevel == 'super_admin'
                                        ? 'SUPER ADMIN'
                                        : 'ADMIN',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: _adminLevel == 'super_admin'
                                          ? Colors.purple.shade700
                                          : Colors.blue.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              onPressed: () => context.go('/web/admin/create-user'),
                              icon: const Icon(Icons.person_add),
                              label: const Text('Create New User'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),

                        // Stats Grid
                        GridView.count(
                          crossAxisCount: 3,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 2.2,
                          children: [
                            _buildStatCard(
                              title: 'Total Patients',
                              value: _stats['total_patients'].toString(),
                              icon: Icons.people,
                              color: Colors.blue,
                              onTap: () => context.go('/web/admin/patients'),
                            ),
                            _buildStatCard(
                              title: 'Total Doctors',
                              value: _stats['total_doctors'].toString(),
                              icon: Icons.medical_services,
                              color: Colors.green,
                              onTap: () => context.go('/web/admin/employees'),
                            ),
                            _buildStatCard(
                              title: 'Lab Technicians',
                              value: _stats['total_lab_techs'].toString(),
                              icon: Icons.science,
                              color: Colors.orange,
                              onTap: () => context.go('/web/admin/employees'),
                            ),
                            _buildStatCard(
                              title: 'Total Appointments',
                              value: _stats['total_appointments'].toString(),
                              icon: Icons.calendar_today,
                              color: Colors.purple,
                            ),
                            _buildStatCard(
                              title: 'Today\'s Appointments',
                              value: _stats['todays_appointments'].toString(),
                              icon: Icons.today,
                              color: Colors.indigo,
                            ),
                            _buildStatCard(
                              title: 'Pending Lab Tests',
                              value: _stats['pending_lab_tests'].toString(),
                              icon: Icons.pending_actions,
                              color: Colors.red,
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // Quick Actions
                        const Text(
                          'Quick Actions',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildActionCard(
                                title: 'Manage Employees',
                                icon: Icons.badge,
                                color: Colors.blue,
                                onTap: () => context.go('/web/admin/employees'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildActionCard(
                                title: 'Manage Patients',
                                icon: Icons.local_hospital,
                                color: Colors.green,
                                onTap: () => context.go('/web/admin/patients'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildActionCard(
                                title: 'Create New User',
                                icon: Icons.person_add,
                                color: Colors.orange,
                                onTap: () => context.go('/web/admin/create-user'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildActionCard(
                                title: 'Seed Database',
                                icon: Icons.cloud_upload,
                                color: Colors.purple,
                                onTap: () => context.go('/web/admin/seed'),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // Recent Activity
                        const Text(
                          'Recent Appointments',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        StreamBuilder<QuerySnapshot>(
                          stream: _firestore
                              .collection('appointments')
                              .orderBy('createdAt', descending: true)
                              .limit(5)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            final appointments = snapshot.data?.docs ?? [];

                            return Card(
                              child: ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: appointments.length,
                                separatorBuilder: (context, index) => const Divider(),
                                itemBuilder: (context, index) {
                                  final data = appointments[index].data() as Map<String, dynamic>;
                                  return ListTile(
                                    leading: const Icon(Icons.event),
                                    title: Text(data['patientName'] ?? 'Unknown'),
                                    subtitle: Text(
                                      'Dr. ${data['doctorName']} - ${data['appointmentTime']}',
                                    ),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        data['status']?.toUpperCase() ?? 'UNKNOWN',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ScheduleGeneratorScreen(),
                                  ),
                                );
                              },
                              child: const Text('Generate Schedules'),
                            ),
                          ),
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
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: color, size: 28),
                  Expanded(
                    child: Text(
                      value,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}