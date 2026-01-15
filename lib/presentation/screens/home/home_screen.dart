// ============================================================================
// lib/presentation/screens/home/home_screen.dart - Updated to use Firestore
// ============================================================================
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/appointment_service.dart';
import '../../../core/services/lab_service.dart';
import '../../../core/services/ai_service.dart';
import '../../../core/models/appointment.dart';
import '../../../core/models/patient_lab_result.dart';
import '../../widgets/app_drawer.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Initialize our services
  final AppointmentService _appointmentService = AppointmentService();
  final LabService _labService = LabService();
  
  bool _isLoadingExplanation = false;
  
  // Get the current user ID from Firebase Auth
  // In production, you'll get this after the user logs in
  String get _currentuid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // For testing, you can return a hardcoded user ID
      // In production, redirect to login if null
      return 'test_patient_id_123'; // Replace with actual user ID after login
    }
    return user.uid;
  }

  Future<void> _showAIExplanation(PatientLabResult labResult) async {
    setState(() => _isLoadingExplanation = true);
    
    try {
      // If AI explanation already exists in the database, show it
      if (labResult.aiExplanation.isNotEmpty) {
        _displayExplanationDialog(labResult.aiExplanation);
        return;
      }

      // Generate new explanation
      // Build a summary of all test results
      String resultsSummary = '';
      labResult.results.forEach((parameter, data) {
        resultsSummary += '$parameter: ${data['value']} ${data['unit']}, ';
      });

      final explanation = await AIService.getLabResultExplanation(
        testName: labResult.testName,
        testValue: resultsSummary,
        referenceRange: 'See individual parameters',
        unit: '',
      );
      
      // Save the explanation to the database for future use
      await _labService.generateAIExplanation(labResult.id);
      
      if (mounted) {
        _displayExplanationDialog(explanation);
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog('Failed to get explanation: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingExplanation = false);
      }
    }
  }

  void _displayExplanationDialog(String explanation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.smart_toy, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text('AI Explanation'),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(explanation),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelAppointment(String appointmentId) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Appointment'),
        content: const Text('Are you sure you want to cancel this appointment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _appointmentService.cancelAppointment(appointmentId);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Appointment cancelled successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to cancel: ${e.toString()}'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.person_outline, color: AppColors.textPrimary),
            onPressed: () {
              context.go('/profile');
            },
          ),
          IconButton(
            icon: Icon(Icons.logout, color: Colors.red),
            onPressed: () async {
              print('🔵 MANUAL SIGN OUT: Button pressed');
              
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Sign Out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              );
              
              if (confirmed == true) {
                await FirebaseAuth.instance.signOut();
                print('✅ MANUAL SIGN OUT: Signed out successfully');
                
                if (mounted) {
                  context.go('/login');
                }
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Text
            const Text(
              'Welcome',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Upcoming Appointments Section
            const Text(
              'Upcoming Appointments',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: 16),
            
            // StreamBuilder listens for real-time updates from Firestore
            // Whenever the data changes in the database, this widget rebuilds
            StreamBuilder<List<Appointment>>(
              stream: _appointmentService.getPatientAppointments(_currentuid),
              builder: (context, snapshot) {
                // Handle loading state
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                // Handle error state
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                // Handle empty state
                final appointments = snapshot.data ?? [];
                if (appointments.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.inputBackground,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Text('No upcoming appointments'),
                    ),
                  );
                }

                // Display appointments
                // Sort by date (nearest first) and take only 2
                final sortedAppointments = List<Appointment>.from(appointments)
                  ..sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));
                
                return Column(
                  children: sortedAppointments.take(2).map((appointment) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.mintLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Doctor Info
                          Row(
                            children: [
                              Icon(Icons.person, size: 24),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  appointment.doctorName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              // Severity badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getSeverityColor(appointment.severityClass),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  appointment.severityClass.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          
                          const SizedBox(width: 8),
                          Text(
                            appointment.doctorSpecialization,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          
                          const SizedBox(height: 12),
                          
                          // Date
                          Row(
                            children: [
                              Icon(Icons.calendar_today, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                DateFormat('MMMM dd, yyyy').format(appointment.appointmentDate),
                                style: const TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 8),
                          
                          // Time
                          Row(
                            children: [
                              Icon(Icons.access_time, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                appointment.appointmentTime,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                          
                          if (appointment.reason.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.notes, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    appointment.reason,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          
                          const SizedBox(height: 16),
                          
                          // Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => _cancelAppointment(appointment.id),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.cancelButton,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  child: const Text(
                                    'Cancel',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    context.push('/doctor-slots/${appointment.doctorId}');
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.rescheduleButton,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  child: const Text(
                                    'Reschedule',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            
            const SizedBox(height: 32),
            
            // Lab Tests Section
            const Text(
              'Lab Tests',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: 16),
            
            // StreamBuilder for lab results
            StreamBuilder<List<PatientLabResult>>(
              stream: _labService.getPatientLabResults(_currentuid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final labResults = snapshot.data ?? [];
                // Sort by date (most recent first)
                labResults.sort((a, b) => b.scheduledDate.compareTo(a.scheduledDate));
                
                if (labResults.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.inputBackground,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Text('No lab tests found'),
                    ),
                  );
                }

                return Column(
                  children: labResults.take(5).map((labResult) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.greenLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                labResult.testName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getStatusColor(labResult.status),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  labResult.status.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(Icons.calendar_today, size: 18),
                              const SizedBox(width: 8),
                              Text(DateFormat('MMMM dd').format(labResult.scheduledDate)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.access_time, size: 18),
                              const SizedBox(width: 8),
                              Text(labResult.scheduledTime),
                            ],
                          ),
                          
                          if (labResult.status == 'completed') ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                TextButton(
                                  onPressed: () {
                                    context.push('/lab-tests');
                                  },
                                  child: Row(
                                    children: [
                                      const Text('Show Report'),
                                      const SizedBox(width: 4),
                                      Icon(Icons.arrow_forward_ios, size: 14),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: _isLoadingExplanation
                                      ? null
                                      : () => _showAIExplanation(labResult),
                                  child: Row(
                                    children: [
                                      if (_isLoadingExplanation)
                                        const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      else
                                        const Text('AI Explanation'),
                                      const SizedBox(width: 4),
                                      if (!_isLoadingExplanation)
                                        Icon(Icons.arrow_forward_ios, size: 14),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/doctors');
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Book Appointment',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  // Helper method to get color based on severity
  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'severe':
        return AppColors.error;
      case 'needs_checkup':
        return AppColors.warning;
      case 'healthy':
        return AppColors.success;
      case 'never_visited':
        return AppColors.primary;
      default:
        return AppColors.textSecondary;
    }
  }

  // Helper method to get color based on lab test status
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppColors.complete;
      case 'pending':
      case 'scheduled':
      case 'ordered':
        return AppColors.pending;
      case 'processing':
      case 'collected':
        return AppColors.warning;
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }
}