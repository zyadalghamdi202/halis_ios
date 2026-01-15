// lib/core/services/appointment_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/appointment.dart';

/// This service handles all appointment-related database operations
/// Think of it as a bridge between your app and Firestore
class AppointmentService {
  // Get a reference to the appointments collection
  // This is like getting a pointer to the "appointments" folder in your database
  final CollectionReference _appointmentsCollection =
      FirebaseFirestore.instance.collection('appointments');

  /// Get all upcoming appointments for a specific patient
  /// Returns a Stream so the UI updates automatically when data changes
  Stream<List<Appointment>> getPatientAppointments(String patientId) {
    // Why snapshots()? It creates a real-time connection to Firestore
    // Every time the data changes, your UI gets updated automatically
    return _appointmentsCollection
        .where('patientId', isEqualTo: patientId)
        .where('appointmentDate', isGreaterThanOrEqualTo: Timestamp.now())
        .where('status', whereIn: ['scheduled', 'confirmed'])
        .orderBy('appointmentDate')
        .limit(10)
        .snapshots()
        .map((snapshot) {
      // Convert each Firestore document to an Appointment object
      return snapshot.docs
          .map((doc) => Appointment.fromFirestore(doc))
          .toList();
    });
  }

  /// Get a single appointment by ID
  /// Use this when you need to show details of one appointment
  Future<Appointment?> getAppointmentById(String appointmentId) async {
    try {
      final doc = await _appointmentsCollection.doc(appointmentId).get();
      
      if (!doc.exists) {
        return null;
      }
      
      return Appointment.fromFirestore(doc);
    } catch (e) {
      print('Error getting appointment: $e');
      rethrow;
    }
  }

  /// Get available appointment slots for a specific doctor and date
  /// This is used when a patient wants to book an appointment
  Future<List<Map<String, dynamic>>> getAvailableSlots({
    required String doctorId,
    required DateTime date,
    String? severityClass,
  }) async {
    try {
      // Start with base query
      Query query = FirebaseFirestore.instance
          .collection('appointmentSlots')
          .where('doctorId', isEqualTo: doctorId)
          .where('date', isEqualTo: Timestamp.fromDate(
              DateTime(date.year, date.month, date.day)))
          .where('isAvailable', isEqualTo: true);

      // If patient has a severity class, filter slots accordingly
      // This ensures patients only see slots they're eligible for
      if (severityClass != null) {
        query = query.where('severityClass', whereIn: [severityClass, 'any']);
      }

      final snapshot = await query.orderBy('timeSlot').get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'slotId': doc.id,
          'timeSlot': data['timeSlot'],
          'timeInterval': data['timeInterval'],
          'severityClass': data['severityClass'],
        };
      }).toList();
    } catch (e) {
      print('Error getting available slots: $e');
      rethrow;
    }
  }

  /// Create a new appointment
  /// This is called when a patient books an appointment
  Future<String> createAppointment(Appointment appointment) async {
    try {
      // Start a Firestore transaction to ensure data consistency
      // If any step fails, all changes are rolled back
      return await FirebaseFirestore.instance.runTransaction((transaction) async {
        // 1. Create the appointment document
        final appointmentRef = _appointmentsCollection.doc();
        final appointmentWithId = appointment.copyWith(
          updatedAt: DateTime.now(),
        );
        
        transaction.set(appointmentRef, appointmentWithId.toFirestore());

        // 2. Mark the slot as unavailable
        // This prevents double-booking
        final slotsQuery = await FirebaseFirestore.instance
            .collection('appointmentSlots')
            .where('doctorId', isEqualTo: appointment.doctorId)
            .where('date', isEqualTo: Timestamp.fromDate(
                DateTime(
                  appointment.appointmentDate.year,
                  appointment.appointmentDate.month,
                  appointment.appointmentDate.day,
                )))
            .where('timeSlot', isEqualTo: appointment.appointmentTime)
            .limit(1)
            .get();

        if (slotsQuery.docs.isNotEmpty) {
          final slotRef = slotsQuery.docs.first.reference;
          transaction.update(slotRef, {
            'isAvailable': false,
            'reservedFor': appointmentRef.id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // 3. Create a notification for the patient
        final notificationRef = FirebaseFirestore.instance
            .collection('notifications')
            .doc();
        
        transaction.set(notificationRef, {
          'uid': appointment.patientId,
          'title': 'Appointment Scheduled',
          'body': 'Your appointment with ${appointment.doctorName} on ${appointment.appointmentTime} has been scheduled.',
          'type': 'appointment_scheduled',
          'relatedId': appointmentRef.id,
          'isRead': false,
          'sentAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        });

        return appointmentRef.id;
      });
    } catch (e) {
      print('Error creating appointment: $e');
      rethrow;
    }
  }

  /// Update an existing appointment
  /// Use this for rescheduling or cancelling
  Future<void> updateAppointment(
    String appointmentId,
    Map<String, dynamic> updates,
  ) async {
    try {
      updates['updatedAt'] = FieldValue.serverTimestamp();
      await _appointmentsCollection.doc(appointmentId).update(updates);
    } catch (e) {
      print('Error updating appointment: $e');
      rethrow;
    }
  }

  /// Cancel an appointment
  /// This makes the slot available again
  Future<void> cancelAppointment(String appointmentId) async {
    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        // 1. Get the appointment details first
        final appointmentDoc = await transaction.get(
          _appointmentsCollection.doc(appointmentId),
        );
        
        if (!appointmentDoc.exists) {
          throw Exception('Appointment not found');
        }

        final appointment = Appointment.fromFirestore(appointmentDoc);

        // 2. Update appointment status to cancelled
        transaction.update(appointmentDoc.reference, {
          'status': 'cancelled',
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // 3. Make the slot available again
        final slotsQuery = await FirebaseFirestore.instance
            .collection('appointmentSlots')
            .where('reservedFor', isEqualTo: appointmentId)
            .limit(1)
            .get();

        if (slotsQuery.docs.isNotEmpty) {
          transaction.update(slotsQuery.docs.first.reference, {
            'isAvailable': true,
            'reservedFor': null,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // 4. Create cancellation notification
        final notificationRef = FirebaseFirestore.instance
            .collection('notifications')
            .doc();
        
        transaction.set(notificationRef, {
          'uid': appointment.patientId,
          'title': 'Appointment Cancelled',
          'body': 'Your appointment with ${appointment.doctorName} has been cancelled.',
          'type': 'appointment_cancelled',
          'relatedId': appointmentId,
          'isRead': false,
          'sentAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      print('Error cancelling appointment: $e');
      rethrow;
    }
  }

  /// Get all appointments for a doctor on a specific date
  /// Used by doctors to see their schedule
  Stream<List<Appointment>> getDoctorAppointments(
    String doctorId,
    DateTime date,
  ) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);

    return _appointmentsCollection
        .where('doctorId', isEqualTo: doctorId)
        .where('appointmentDate', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('appointmentDate', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .where('status', whereIn: ['scheduled', 'confirmed'])
        .orderBy('appointmentDate')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Appointment.fromFirestore(doc))
          .toList();
    });
  }

  /// Get suggested appointment based on patient's severity and preferences
  /// This is the smart scheduling feature
  Future<Map<String, dynamic>?> getSuggestedAppointment({
    required String doctorId,
    required String patientId,
    required String severityClass,
    required String preferredTimeInterval,
  }) async {
    try {
      // Look for slots in the next 30 days
      final today = DateTime.now();
      final thirtyDaysFromNow = today.add(const Duration(days: 30));

      // First, try to find a slot matching both severity and time preference
      final matchingSlots = await FirebaseFirestore.instance
          .collection('appointmentSlots')
          .where('doctorId', isEqualTo: doctorId)
          .where('severityClass', whereIn: [severityClass, 'any'])
          .where('timeInterval', isEqualTo: preferredTimeInterval)
          .where('isAvailable', isEqualTo: true)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(thirtyDaysFromNow))
          .orderBy('date')
          .limit(1)
          .get();

      if (matchingSlots.docs.isNotEmpty) {
        final slotData = matchingSlots.docs.first.data();
        return {
          'slotId': matchingSlots.docs.first.id,
          'date': (slotData['date'] as Timestamp).toDate(),
          'timeSlot': slotData['timeSlot'],
          'timeInterval': slotData['timeInterval'],
          'isSuggested': true,
        };
      }

      // If no perfect match, find any slot matching severity
      final anySeveritySlot = await FirebaseFirestore.instance
          .collection('appointmentSlots')
          .where('doctorId', isEqualTo: doctorId)
          .where('severityClass', whereIn: [severityClass, 'any'])
          .where('isAvailable', isEqualTo: true)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(thirtyDaysFromNow))
          .orderBy('date')
          .limit(1)
          .get();

      if (anySeveritySlot.docs.isNotEmpty) {
        final slotData = anySeveritySlot.docs.first.data();
        return {
          'slotId': anySeveritySlot.docs.first.id,
          'date': (slotData['date'] as Timestamp).toDate(),
          'timeSlot': slotData['timeSlot'],
          'timeInterval': slotData['timeInterval'],
          'isSuggested': true,
        };
      }

      return null; // No available slots found
    } catch (e) {
      print('Error getting suggested appointment: $e');
      rethrow;
    }
  }
}