// lib/presentation/web/dashboard/web_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_colors.dart';

class WebDashboardScreen extends StatefulWidget {
  const WebDashboardScreen({super.key});

  @override
  State<WebDashboardScreen> createState() => _WebDashboardScreenState();
}

class _WebDashboardScreenState extends State<WebDashboardScreen> {
  int _selectedIndex = 0;
  String doctorName = '';
  String doctorId = '';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _fetchDoctorInfo();
  }

  Future<void> _fetchDoctorInfo() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Get the doctor document using the current user's UID as document ID
        final doctorDoc = await _firestore
            .collection('users')
            .doc(user.uid)
            .get();
        
        if (doctorDoc.exists) {
          final docData = doctorDoc.data() as Map<String, dynamic>;
          setState(() {
            doctorId = user.uid;
            doctorName = docData['fullName'] ?? 'Unknown';
          });
          print('Doctor found: $doctorName (ID: $doctorId)');
        } else {
          print('Doctor document not found for user: ${user.uid}');
        }
      }
    } catch (e) {
      print('Error fetching doctor info: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: _buildMainContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 250,
      color: AppColors.primary,
      child: Column(
        children: [
          _buildLogo(),
          const Divider(color: Colors.white24, height: 1),
          _buildUserInfo(),
          const Divider(color: Colors.white24, height: 1),
          _buildNavigationItems(),
          const Divider(color: Colors.white24, height: 1),
          _buildLogoutButton(),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.medical_services,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'HALIS',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.white,
            child: Icon(Icons.person, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctorName.isNotEmpty ? doctorName : 'Loading...',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Text(
                  'Doctor',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationItems() {
    return Expanded(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _buildNavItem(icon: Icons.dashboard, label: 'Dashboard', index: 0),
          _buildNavItem(icon: Icons.calendar_today, label: 'My Schedule', index: 1),
          _buildNavItem(icon: Icons.people, label: 'Patients', index: 2),
          _buildNavItem(icon: Icons.science, label: 'Lab Results', index: 3),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return ListTile(
      leading: const Icon(Icons.logout, color: Colors.white),
      title: const Text(
        'Logout',
        style: TextStyle(color: Colors.white),
      ),
      onTap: () async {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          context.go('/web/auth');
        }
      },
    );
  }

  Widget _buildNavItem({required IconData icon, required String label, required int index}) {
    final isSelected = _selectedIndex == index;
    return ListTile(
      selected: isSelected,
      selectedTileColor: Colors.white12,
      leading: Icon(icon, color: Colors.white),
      title: Text(
        label,
        style: const TextStyle(color: Colors.white),
      ),
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
      },
    );
  }

  Widget _buildMainContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboardContent();
      case 1:
        Future.microtask(() => context.go('/web/appointments'));
        return _buildDashboardContent();
      case 2:
        Future.microtask(() => context.go('/web/patients'));
        return _buildDashboardContent();
      case 3:
        Future.microtask(() => context.go('/web/lab_results'));
        return _buildDashboardContent();
      default:
        return _buildDashboardContent();
    }
  }

  Widget _buildDashboardContent() {
    return Container(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Dashboard',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Today: ${DateTime.now().toString().split(' ')[0]}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            // Statistics Row
            StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('appointments')
                  .where('doctorId', isEqualTo: doctorId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Row(
                    children: List.generate(
                      4,
                      (index) => Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }

                final allAppointments = snapshot.data?.docs ?? [];
                
                // Filter for today's appointments
                final today = DateTime.now();
                final todayStart = DateTime(today.year, today.month, today.day);
                final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59);
                
                final todayAppointments = allAppointments.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
                  return appointmentDate.isAfter(todayStart) && 
                         appointmentDate.isBefore(todayEnd);
                }).toList();

                // Calculate statistics
                int totalAppointments = todayAppointments.length;
                int pendingCount = todayAppointments.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return data['status'] == 'scheduled' || data['status'] == 'confirmed';
                }).length;
                
                int completedCount = todayAppointments.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return data['status'] == 'completed';
                }).length;
                
                int severeCount = todayAppointments.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return data['severityClass'] == 'severe';
                }).length;

                return Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        title: "Today's Appointments",
                        value: totalAppointments.toString(),
                        icon: Icons.calendar_today,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        title: 'Pending',
                        value: pendingCount.toString(),
                        icon: Icons.schedule,
                        color: const Color(0xFFFF9800),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        title: 'Completed',
                        value: completedCount.toString(),
                        icon: Icons.check_circle,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        title: 'Severe Cases',
                        value: severeCount.toString(),
                        icon: Icons.warning,
                        color: const Color(0xFFF44336),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
            // Today's Appointments Section
            const Text(
              "Today's Schedule",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('appointments')
                  .where('doctorId', isEqualTo: doctorId)
                  .orderBy('appointmentDate', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final allAppointments = snapshot.data?.docs ?? [];
                
                // Filter for today's appointments
                final today = DateTime.now();
                final todayStart = DateTime(today.year, today.month, today.day);
                final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59);
                
                final todayAppointments = allAppointments.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
                  return appointmentDate.isAfter(todayStart) && 
                         appointmentDate.isBefore(todayEnd);
                }).toList();

                if (todayAppointments.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'No appointments for today',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return Column(
                  children: todayAppointments.map((appointmentDoc) {
                    final data = appointmentDoc.data() as Map<String, dynamic>;
                    final severityClass = data['severityClass'] ?? 'healthy';
                    final appointmentStatus = data['status'] ?? 'scheduled';
                    final severityColors = {
                      'severe': const Color(0xFFF44336),
                      'needs_checkup': const Color(0xFFFF9800),
                      'healthy': const Color(0xFF4CAF50),
                      'never_visited': const Color(0xFF2196F3),
                    };

                    // Determine button state based on appointment status
                    bool isCheckInEnabled = appointmentStatus == 'scheduled' || 
                                           appointmentStatus == 'confirmed';
                    String buttonLabel = appointmentStatus == 'checked-in'
                        ? 'Checked In'
                        : appointmentStatus == 'completed'
                            ? 'Completed'
                            : 'Check In';
                    Color buttonColor = appointmentStatus == 'checked-in'
                        ? const Color(0xFF2196F3)
                        : appointmentStatus == 'completed'
                            ? const Color(0xFF4CAF50)
                            : severityColors[severityClass] ?? Colors.grey;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: severityColors[severityClass] ?? Colors.grey,
                          child: Text(
                            (data['patientName'] ?? 'P')[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(data['patientName'] ?? 'Unknown Patient'),
                        subtitle: Text(
                          '${data['appointmentTime'] ?? "N/A"} • Severity: ${_getSeverityLabel(severityClass)} • Status: $appointmentStatus',
                        ),
                        trailing: SizedBox(
                          width: 100,
                          child: ElevatedButton(
                            onPressed: isCheckInEnabled
                                ? () => _handleCheckIn(
                                      appointmentDoc.id,
                                      data['patientId'] as String,
                                    )
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: buttonColor,
                              disabledBackgroundColor: Colors.grey[300],
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: Text(
                              buttonLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 32),
            // Overall Statistics Row
            Row(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _firestore
                        .collection('appointments')
                        .where('doctorId', isEqualTo: doctorId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final appointments = snapshot.data?.docs.length ?? 0;
                      return _buildStatCard(
                        title: 'Total Appointments',
                        value: appointments.toString(),
                        icon: Icons.calendar_today,
                        color: AppColors.primary,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _firestore
                        .collection('appointments')
                        .where('doctorId', isEqualTo: doctorId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final appointmentDocs = snapshot.data?.docs ?? [];
                      final uniquePatients = <String>{};
                      for (var doc in appointmentDocs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final patientId = data['patientId'] as String?;
                        if (patientId != null) {
                          uniquePatients.add(patientId);
                        }
                      }
                      return _buildStatCard(
                        title: 'Assigned Patients',
                        value: uniquePatients.length.toString(),
                        icon: Icons.people,
                        color: AppColors.success,
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleCheckIn(String appointmentId, String patientId) async {
    try {
      // Update appointment status to checked-in
      await _firestore.collection('appointments').doc(appointmentId).update({
        'status': 'checked-in',
        'checkedInAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Patient checked in successfully')),
        );

        // Navigate to patient detail screen
        context.go(
          '/web/patient/$patientId/$appointmentId',
        );
      }
    } catch (e) {
      print('Error checking in patient: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to check in patient')),
        );
      }
    }
  }

  String _getSeverityLabel(String severity) {
    return {
      'severe': 'Urgent - Severe',
      'needs_checkup': 'Needs Checkup',
      'healthy': 'Regular - Healthy',
      'never_visited': 'First Visit',
    }[severity] ??
        'Unknown';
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