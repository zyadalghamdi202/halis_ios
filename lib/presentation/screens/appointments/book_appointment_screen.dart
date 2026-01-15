// ============================================================================
// lib/presentation/screens/appointments/book_appointment_screen.dart
// FIXED: Now creates real appointments in Firebase
// ============================================================================
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/appointment_service.dart';
import '../../../core/models/appointment.dart';

class BookAppointmentScreen extends StatefulWidget {
  final String doctorId;
  final String? selectedDate;
  final String? selectedTime;
  
  const BookAppointmentScreen({
    super.key,
    required this.doctorId,
    this.selectedDate,
    this.selectedTime,
  });

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final AppointmentService _appointmentService = AppointmentService();
  final _reasonController = TextEditingController();
  bool _isBooking = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }
  Future<void> _bookAppointment() async {
    print('🔵 BOOKING DEBUG: Starting booking process...');
    
    final user = FirebaseAuth.instance.currentUser;
    
    // Debug Step 1: Check if user is authenticated
    print('🔵 BOOKING DEBUG: Current user = ${user?.uid}');
    print('🔵 BOOKING DEBUG: User email = ${user?.email}');
    
    if (user == null) {
      print('🔴 BOOKING DEBUG: User is NULL - not authenticated!');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login first')),
      );
      return;
    }

    setState(() => _isBooking = true);

    try {
      // Debug Step 2: Check user document exists
      print('🔵 BOOKING DEBUG: Fetching user document for ${user.uid}');
      
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      
      if (!userDoc.exists) {
        print('🔴 BOOKING DEBUG: User document does NOT exist in Firestore!');
        throw Exception('User profile not found. Please contact support.');
      }
      
      final userData = userDoc.data()!;
      print('🔵 BOOKING DEBUG: User data loaded successfully');
      print('🔵 BOOKING DEBUG: User name = ${userData['fullName']}');
      print('🔵 BOOKING DEBUG: User role = ${userData['role']}');
      
      final patientName = userData['fullName'] as String;

      // Debug Step 3: Get data from previous screen
      final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
      print('🔵 BOOKING DEBUG: Extra data from previous screen = $extra');
      
      final doctorName = extra?['doctorName'] as String? ?? 'Doctor';
      final doctorSpec = extra?['doctorSpecialization'] as String? ?? 'Specialist';
      final appointmentDate = extra?['appointmentDate'] as DateTime? ?? DateTime.now();
      
      print('🔵 BOOKING DEBUG: Doctor ID = ${widget.doctorId}');
      print('🔵 BOOKING DEBUG: Doctor Name = $doctorName');
      print('🔵 BOOKING DEBUG: Appointment Date = $appointmentDate');
      print('🔵 BOOKING DEBUG: Selected Time = ${widget.selectedTime}');

      // Debug Step 4: Create appointment object
      // NOTE: doctorId is actually doctor.uid (the user's UID), not doctor.id (doctors collection doc ID)
      final appointmentData = {
        'appointmentNumber': 'APT-${const Uuid().v4().substring(0, 8)}',
        'patientId': user.uid,  // CRITICAL: Must match authenticated user
        'patientName': patientName,
        'doctorId': widget.doctorId,  // This is the doctor's user ID (doctor.uid)
        'doctorName': doctorName,
        'doctorSpecialization': doctorSpec,
        'appointmentDate': Timestamp.fromDate(appointmentDate),
        'appointmentTime': widget.selectedTime ?? '11:00 AM',
        'timeSlot': _getTimeSlot(widget.selectedTime ?? '11:00 AM'),
        'duration': 30,
        'preferredTimeInterval': _getTimeSlot(widget.selectedTime ?? '11:00 AM'),
        'preferredIntervalOrder': 1,
        'severityClass': 'healthy',
        'severityScore': 5,
        'classifiedBy': null,
        'classifiedAt': null,
        'status': 'scheduled',
        'confirmationStatus': 'pending',
        'confirmationDate': null,
        'isSuggested': false,
        'isPatientSelected': true,
        'scheduledBy': 'patient',
        'reason': _reasonController.text.trim(),
        'notes': '',
        'symptoms': [],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': user.uid,  // CRITICAL: Must match authenticated user
      };

      print('🔵 BOOKING DEBUG: Appointment data prepared:');
      print('   - patientId: ${appointmentData['patientId']}');
      print('   - createdBy: ${appointmentData['createdBy']}');
      print('   - doctorId: ${appointmentData['doctorId']}');
      print('   - status: ${appointmentData['status']}');

      // Debug Step 5: Use transaction to prevent double-booking
      print('🔵 BOOKING DEBUG: Attempting to write to Firestore with transaction...');
      
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        // Check if slot is still available (prevents race condition)
        final appointmentDateOnly = DateTime(
          appointmentDate.year,
          appointmentDate.month,
          appointmentDate.day,
        );
        
        final slotsSnapshot = await FirebaseFirestore.instance
            .collection('appointmentSlots')
            .where('doctorId', isEqualTo: widget.doctorId)
            .where('date', isEqualTo: Timestamp.fromDate(appointmentDateOnly))
            .where('timeSlot', isEqualTo: widget.selectedTime ?? '11:00 AM')
            .where('isAvailable', isEqualTo: true)
            .limit(1)
            .get();

        if (slotsSnapshot.docs.isEmpty) {
          throw Exception('This appointment slot is no longer available. Another patient may have just booked it.');
        }

        // Slot is available, now create the appointment atomically
        final appointmentRef = FirebaseFirestore.instance.collection('appointments').doc();
        transaction.set(appointmentRef, appointmentData);

        // Mark the slot as unavailable
        final slotRef = slotsSnapshot.docs.first.reference;
        transaction.update(slotRef, {
          'isAvailable': false,
          'reservedFor': appointmentRef.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      print('✅ BOOKING DEBUG: SUCCESS! Appointment created with transaction');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Appointment booked successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        
        context.go('/booking-confirm');
      }
    } on FirebaseException catch (e) {
      print('🔴 BOOKING DEBUG: Firebase Exception!');
      print('   - Code: ${e.code}');
      print('   - Message: ${e.message}');
      print('   - Plugin: ${e.plugin}');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Firebase Error: ${e.code}\n${e.message}'),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      print('🔴 BOOKING DEBUG: General Exception: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBooking = false);
      }
    }
  }

  String _getTimeSlot(String time) {
    final hour = int.tryParse(time.split(':')[0]) ?? 9;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }
  // Future<void> _bookAppointment() async {
  //   final user = FirebaseAuth.instance.currentUser;
  //   if (user == null) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Please login first')),
  //     );
  //     return;
  //   }

  //   setState(() => _isBooking = true);

  //   try {
  //     // Get user details
  //     final userDoc = await FirebaseFirestore.instance
  //         .collection('users')
  //         .doc(user.uid)
  //         .get();
      
  //     final userData = userDoc.data()!;
  //     final patientName = userData['fullName'] as String;

  //     // Get doctor details (passed from previous screen)
  //     final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
  //     final doctorName = extra?['doctorName'] as String? ?? 'Doctor';
  //     final doctorSpec = extra?['doctorSpecialization'] as String? ?? 'Specialist';
  //     final appointmentDate = extra?['appointmentDate'] as DateTime? ?? DateTime.now();
      
  //     // Create appointment
  //     final appointment = Appointment(
  //       id: '', // Will be set by Firestore
  //       appointmentNumber: 'APT-${const Uuid().v4().substring(0, 8)}',
  //       patientId: user.uid,
  //       patientName: patientName,
  //       doctorId: widget.doctorId,
  //       doctorName: doctorName,
  //       doctorSpecialization: doctorSpec,
  //       appointmentDate: appointmentDate,
  //       appointmentTime: widget.selectedTime ?? '11:00 AM',
  //       timeSlot: _getTimeSlot(widget.selectedTime ?? '11:00 AM'),
  //       preferredTimeInterval: _getTimeSlot(widget.selectedTime ?? '11:00 AM'),
  //       severityClass: 'healthy', // Default for new bookings
  //       reason: _reasonController.text.trim(),
  //       createdAt: DateTime.now(),
  //       updatedAt: DateTime.now(),
  //       createdBy: user.uid,
  //     );

  //     await _appointmentService.createAppointment(appointment);

  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(
  //           content: Text('Appointment booked successfully!'),
  //           backgroundColor: Colors.green,
  //         ),
  //       );
        
  //       context.go('/booking-confirm');
  //     }
  //   } catch (e) {
  //     print('Error booking appointment: $e');
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text('Failed to book appointment: $e'),
  //           backgroundColor: AppColors.error,
  //         ),
  //       );
  //     }
  //   } finally {
  //     if (mounted) {
  //       setState(() => _isBooking = false);
  //     }
  //   }
  // }

  // String _getTimeSlot(String time) {
  //   final hour = int.tryParse(time.split(':')[0]) ?? 9;
  //   if (hour < 12) return 'morning';
  //   if (hour < 17) return 'afternoon';
  //   return 'evening';
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Book Appointment',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Confirm Your\nAppointment',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Appointment Details Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.mintLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        widget.selectedDate ?? 'December 31',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Time
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        widget.selectedTime ?? '11:00 AM',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Reason for visit
            const Text(
              'Reason for visit (optional)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Describe your symptoms or reason for visit...',
                filled: true,
                fillColor: AppColors.inputBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Book Button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isBooking ? null : _bookAppointment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isBooking
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Confirm Booking',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}