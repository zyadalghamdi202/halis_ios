// lib/presentation/web/appointments/web_appointments_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';

class WebAppointmentsScreen extends StatefulWidget {
  const WebAppointmentsScreen({super.key});

  @override
  State<WebAppointmentsScreen> createState() => _WebAppointmentsScreenState();
}

class _WebAppointmentsScreenState extends State<WebAppointmentsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _doctorId = '';
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _fetchDoctorId();
  }

  Future<void> _fetchDoctorId() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Use the user's UID directly instead of querying doctors collection
        setState(() {
          _doctorId = user.uid;
        });
        print('Doctor ID set to user UID: $_doctorId');
      }
    } catch (e) {
      print('Error fetching doctor ID: $e');
    }
  }

  void _classifySeverity(String appointmentId, Map<String, dynamic> data) {
    String selectedSeverity = data['severityClass'] ?? 'healthy';
    
    final severityOptions = {
      'severe': 'Severe - Urgent',
      'needs_checkup': 'Needs Checkup',
      'healthy': 'Healthy - Regular',
      'never_visited': 'First Visit',
    };

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Classify Severity'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Patient: ${data['patientName'] ?? "Unknown"}'),
                Text('Date: ${DateFormat('MMM dd, yyyy').format((data['appointmentDate'] as Timestamp).toDate())}'),
                Text('Time: ${data['appointmentTime'] ?? "N/A"}'),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedSeverity,
                  decoration: const InputDecoration(
                    labelText: 'Severity Level',
                    border: OutlineInputBorder(),
                  ),
                  items: severityOptions.entries.map((entry) {
                    return DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedSeverity = value ?? selectedSeverity);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  _firestore.collection('appointments').doc(appointmentId).update({
                    'severityClass': selectedSeverity,
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Severity updated successfully')),
                  );
                },
                child: const Text('Save'),
              ),
            ],
          ),
        );
      },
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Schedule'),
        backgroundColor: AppColors.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/web/dashboard'),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Calendar Navigation
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () {
                      setState(() {
                        _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, _selectedDate.day);
                      });
                    },
                  ),
                  Column(
                    children: [
                      Text(
                        DateFormat('MMMM yyyy').format(_selectedDate),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        DateFormat('EEEE').format(_selectedDate),
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () {
                      setState(() {
                        _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1, _selectedDate.day);
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Appointments for selected month
            Expanded(
              child: _doctorId.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : StreamBuilder<QuerySnapshot>(
                      stream: _firestore
                          .collection('appointments')
                          .where('doctorId', isEqualTo: _doctorId)
                          .where('status', whereIn: ['scheduled', 'confirmed'])
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError) {
                          return Center(child: Text('Error: ${snapshot.error}'));
                        }

                        final allAppointments = snapshot.data?.docs ?? [];
                        
                        // Filter appointments for the selected month
                        final monthAppointments = allAppointments.where((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
                          return appointmentDate.year == _selectedDate.year &&
                              appointmentDate.month == _selectedDate.month;
                        }).toList();

                        // Group by date
                        final Map<String, List<DocumentSnapshot>> groupedByDate = {};
                        for (var appointment in monthAppointments) {
                          final data = appointment.data() as Map<String, dynamic>;
                          final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
                          final dateKey = DateFormat('yyyy-MM-dd').format(appointmentDate);
                          
                          if (!groupedByDate.containsKey(dateKey)) {
                            groupedByDate[dateKey] = [];
                          }
                          groupedByDate[dateKey]!.add(appointment);
                        }

                        if (groupedByDate.isEmpty) {
                          return Center(
                            child: Text(
                              'No appointments for ${DateFormat('MMMM yyyy').format(_selectedDate)}',
                              style: const TextStyle(fontSize: 16),
                            ),
                          );
                        }

                        // Sort by date
                        final sortedDates = groupedByDate.keys.toList()..sort();

                        return ListView.builder(
                          itemCount: sortedDates.length,
                          itemBuilder: (context, index) {
                            final dateKey = sortedDates[index];
                            final appointmentsForDate = groupedByDate[dateKey]!;
                            final dateTime = DateTime.parse(dateKey);

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Date Header
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: Text(
                                    '${DateFormat('EEEE, MMM dd').format(dateTime)} (${appointmentsForDate.length} appointment${appointmentsForDate.length > 1 ? 's' : ''})',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                // Appointments for this date
                                ...appointmentsForDate.map((appointment) {
                                  final data = appointment.data() as Map<String, dynamic>;
                                  final severityClass = data['severityClass'] ?? 'healthy';
                                  final appointmentStatus = data['status'] ?? 'scheduled';
                                  final severityColors = {
                                    'severe': Colors.red,
                                    'needs_checkup': Colors.orange,
                                    'healthy': Colors.green,
                                    'never_visited': Colors.blue,
                                  };

                                  // Determine button state based on appointment status
                                  bool isCheckInEnabled = appointmentStatus == 'scheduled';
                                  String buttonLabel = appointmentStatus == 'checked-in'
                                      ? 'Checked In'
                                      : appointmentStatus == 'completed'
                                          ? 'Completed'
                                          : 'Check In';
                                  Color buttonColor = appointmentStatus == 'checked-in'
                                      ? Colors.blue
                                      : appointmentStatus == 'completed'
                                          ? Colors.green
                                          : severityColors[severityClass] ?? Colors.grey;

                                  return Card(
                                    margin: const EdgeInsets.symmetric(vertical: 8),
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
                                        '${data['appointmentTime'] ?? "N/A"} • ${_getSeverityLabel(severityClass)} • $appointmentStatus',
                                      ),
                                      trailing: SizedBox(
                                        width: 220,
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            // Classify button
                                            SizedBox(
                                              width: 100,
                                              child: ElevatedButton(
                                                onPressed: () => _classifySeverity(appointment.id, data),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: severityColors[severityClass] ?? Colors.grey,
                                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                                ),
                                                child: const Text(
                                                  'Classify',
                                                  style: TextStyle(color: Colors.white, fontSize: 11),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            // Check-in button
                                            SizedBox(
                                              width: 100,
                                              child: ElevatedButton(
                                                onPressed: isCheckInEnabled
                                                    ? () => _handleCheckIn(
                                                          appointment.id,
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
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ],
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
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
}
