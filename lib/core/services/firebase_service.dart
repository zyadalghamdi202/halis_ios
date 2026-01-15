// lib/core/services/firebase_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/appointment.dart';
import '../models/patient.dart';
import '../models/doctor.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collections
  CollectionReference get _appointmentsCollection => 
      _firestore.collection('appointments');
  CollectionReference get _patientsCollection => 
      _firestore.collection('patients');
  CollectionReference get _doctorsCollection => 
      _firestore.collection('users');
  CollectionReference get _labResultsCollection => 
      _firestore.collection('lab_results');

  // ============ APPOINTMENTS ============
  
  /// Get all appointments
  Stream<List<Appointment>> getAppointments() {
    return _appointmentsCollection
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Appointment.fromJson({
                  ...doc.data() as Map<String, dynamic>,
                  'id': doc.id,
                }))
            .toList());
  }

  /// Get appointments by doctor ID
  Stream<List<Appointment>> getAppointmentsByDoctor(String doctorId) {
    return _appointmentsCollection
        .where('doctorId', isEqualTo: doctorId)
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Appointment.fromJson({
                  ...doc.data() as Map<String, dynamic>,
                  'id': doc.id,
                }))
            .toList());
  }

  /// Get appointments by patient ID
  Stream<List<Appointment>> getAppointmentsByPatient(String patientId) {
    return _appointmentsCollection
        .where('patientId', isEqualTo: patientId)
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Appointment.fromJson({
                  ...doc.data() as Map<String, dynamic>,
                  'id': doc.id,
                }))
            .toList());
  }

  /// Get appointments by date range
  Stream<List<Appointment>> getAppointmentsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) {
    return _appointmentsCollection
        .where('dateTime', isGreaterThanOrEqualTo: startDate)
        .where('dateTime', isLessThanOrEqualTo: endDate)
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Appointment.fromJson({
                  ...doc.data() as Map<String, dynamic>,
                  'id': doc.id,
                }))
            .toList());
  }

  /// Add new appointment
  Future<String> addAppointment(Appointment appointment) async {
    try {
      final docRef = await _appointmentsCollection.add(appointment.toJson());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add appointment: $e');
    }
  }

  /// Update appointment
  Future<void> updateAppointment(String id, Appointment appointment) async {
    try {
      await _appointmentsCollection.doc(id).update(appointment.toJson());
    } catch (e) {
      throw Exception('Failed to update appointment: $e');
    }
  }

  /// Delete appointment
  Future<void> deleteAppointment(String id) async {
    try {
      await _appointmentsCollection.doc(id).delete();
    } catch (e) {
      throw Exception('Failed to delete appointment: $e');
    }
  }

  /// Update appointment status
  Future<void> updateAppointmentStatus(String id, String status) async {
    try {
      await _appointmentsCollection.doc(id).update({'status': status});
    } catch (e) {
      throw Exception('Failed to update appointment status: $e');
    }
  }

  // ============ PATIENTS ============
  
  /// Get all patients
  Stream<List<Patient>> getPatients() {
    return _patientsCollection
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Patient.fromJson({
                  ...doc.data() as Map<String, dynamic>,
                  'id': doc.id,
                }))
            .toList());
  }

  /// Get patient by ID
  Future<Patient?> getPatient(String id) async {
    try {
      final doc = await _patientsCollection.doc(id).get();
      if (doc.exists) {
        return Patient.fromJson({
          ...doc.data() as Map<String, dynamic>,
          'id': doc.id,
        });
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get patient: $e');
    }
  }

  /// Search patients
  Stream<List<Patient>> searchPatients(String query) {
    return _patientsCollection
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThanOrEqualTo: '$query\uf8ff')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Patient.fromJson({
                  ...doc.data() as Map<String, dynamic>,
                  'id': doc.id,
                }))
            .toList());
  }

  /// Add new patient
  Future<String> addPatient(Patient patient) async {
    try {
      final docRef = await _patientsCollection.add(patient.toJson());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add patient: $e');
    }
  }

  /// Update patient
  Future<void> updatePatient(String id, Patient patient) async {
    try {
      await _patientsCollection.doc(id).update(patient.toJson());
    } catch (e) {
      throw Exception('Failed to update patient: $e');
    }
  }

  // ============ DOCTORS ============
  
  /// Get all doctors
  Stream<List<Doctor>> getDoctors() {
    return _doctorsCollection
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Doctor.fromJson({
                  ...doc.data() as Map<String, dynamic>,
                  'id': doc.id,
                }))
            .toList());
  }

  /// Get doctor by ID
  Future<Doctor?> getDoctor(String id) async {
    try {
      final doc = await _doctorsCollection.doc(id).get();
      if (doc.exists) {
        return Doctor.fromJson({
          ...doc.data() as Map<String, dynamic>,
          'id': doc.id,
        });
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get doctor: $e');
    }
  }

  // ============ LAB RESULTS ============
  
  /// Get lab results by patient ID
  Stream<List<LabResult>> getLabResultsByPatient(String patientId) {
    return _labResultsCollection
        .where('patientId', isEqualTo: patientId)
        .orderBy('scheduledDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LabResult.fromJson({
                  ...doc.data() as Map<String, dynamic>,
                  'id': doc.id,
                }))
            .toList());
  }

  /// Add lab result
  Future<String> addLabResult(LabResult labResult) async {
    try {
      final docRef = await _labResultsCollection.add(labResult.toJson());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add lab result: $e');
    }
  }

  /// Update lab result
  Future<void> updateLabResult(String id, LabResult labResult) async {
    try {
      await _labResultsCollection.doc(id).update(labResult.toJson());
    } catch (e) {
      throw Exception('Failed to update lab result: $e');
    }
  }

  // ============ STATISTICS ============
  
  /// Get appointment statistics for dashboard
  Future<Map<String, int>> getAppointmentStats(String doctorId) async {
    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      // Today's appointments
      final todaySnapshot = await _appointmentsCollection
          .where('doctorId', isEqualTo: doctorId)
          .where('dateTime', isGreaterThanOrEqualTo: todayStart)
          .where('dateTime', isLessThan: todayEnd)
          .get();

      // Pending appointments
      final pendingSnapshot = await _appointmentsCollection
          .where('doctorId', isEqualTo: doctorId)
          .where('status', isEqualTo: 'Pending')
          .get();

      // Completed today
      final completedTodaySnapshot = await _appointmentsCollection
          .where('doctorId', isEqualTo: doctorId)
          .where('dateTime', isGreaterThanOrEqualTo: todayStart)
          .where('dateTime', isLessThan: todayEnd)
          .where('status', isEqualTo: 'Completed')
          .get();

      return {
        'today': todaySnapshot.docs.length,
        'pending': pendingSnapshot.docs.length,
        'completedToday': completedTodaySnapshot.docs.length,
      };
    } catch (e) {
      throw Exception('Failed to get appointment stats: $e');
    }
  }

  /// Generate appointments based on algorithm
  Future<void> generateAppointments({
    required String doctorId,
    required DateTime startDate,
    required DateTime endDate,
    required List<String> availableTimeSlots,
  }) async {
    try {
      // Get all patients who need appointments
      final patientsSnapshot = await _patientsCollection.get();
      final patients = patientsSnapshot.docs
          .map((doc) => Patient.fromJson({
                ...doc.data() as Map<String, dynamic>,
                'id': doc.id,
              }))
          .toList();

      // Sort by severity: Severe > Needs checkup > Healthy
      patients.sort((a, b) {
        final severityOrder = {'Severe': 0, 'Needs checkup': 1, 'Healthy': 2};
        return (severityOrder[a.severity] ?? 3)
            .compareTo(severityOrder[b.severity] ?? 3);
      });

      // Generate time slots
      final slots = <DateTime>[];
      var currentDate = startDate;
      
      while (currentDate.isBefore(endDate)) {
        for (final timeSlot in availableTimeSlots) {
          final hour = int.parse(timeSlot.split(':')[0]);
          final slotTime = DateTime(
            currentDate.year,
            currentDate.month,
            currentDate.day,
            hour,
          );
          if (slotTime.isAfter(DateTime.now())) {
            slots.add(slotTime);
          }
        }
        currentDate = currentDate.add(const Duration(days: 1));
      }

      // Assign appointments
      final batch = _firestore.batch();
      for (var i = 0; i < patients.length && i < slots.length; i++) {
        final appointment = Appointment(
          id: '',
          patientId: patients[i].id,
          patientName: patients[i].name,
          doctorId: doctorId,
          doctorName: 'Dr. Name', // Get from doctor object
          dateTime: slots[i],
          timePreference: _getTimePreference(slots[i].hour),
          severity: patients[i].severity,
          status: 'Pending',
          department: 'Cardiology', // Get from doctor
        );
        
        final docRef = _appointmentsCollection.doc();
        batch.set(docRef, appointment.toJson());
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to generate appointments: $e');
    }
  }

  String _getTimePreference(int hour) {
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }
}

// lib/core/models/appointment.dart
class Appointment {
  final String id;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final DateTime dateTime;
  final String timePreference;
  final String severity;
  final String status;
  final String department;

  Appointment({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.dateTime,
    required this.timePreference,
    required this.severity,
    required this.status,
    required this.department,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'] as String,
      patientId: json['patientId'] as String,
      patientName: json['patientName'] as String,
      doctorId: json['doctorId'] as String,
      doctorName: json['doctorName'] as String,
      dateTime: (json['dateTime'] as Timestamp).toDate(),
      timePreference: json['timePreference'] as String,
      severity: json['severity'] as String,
      status: json['status'] as String,
      department: json['department'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'dateTime': Timestamp.fromDate(dateTime),
      'timePreference': timePreference,
      'severity': severity,
      'status': status,
      'department': department,
    };
  }
}

// lib/core/models/patient.dart
class Patient {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String severity;
  final DateTime? lastVisit;
  final int missedAppointments;

  Patient({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.severity,
    this.lastVisit,
    this.missedAppointments = 0,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {
    return Patient(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      severity: json['severity'] as String,
      lastVisit: json['lastVisit'] != null
          ? (json['lastVisit'] as Timestamp).toDate()
          : null,
      missedAppointments: json['missedAppointments'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'severity': severity,
      'lastVisit': lastVisit != null ? Timestamp.fromDate(lastVisit!) : null,
      'missedAppointments': missedAppointments,
    };
  }
}

// lib/core/models/doctor.dart
class Doctor {
  final String id;
  final String name;
  final String specialty;
  final String department;
  final List<String> availableTimeSlots;

  Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.department,
    required this.availableTimeSlots,
  });

  factory Doctor.fromJson(Map<String, dynamic> json) {
    return Doctor(
      id: json['id'] as String,
      name: json['name'] as String,
      specialty: json['specialty'] as String,
      department: json['department'] as String,
      availableTimeSlots: List<String>.from(json['availableTimeSlots'] as List),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'specialty': specialty,
      'department': department,
      'availableTimeSlots': availableTimeSlots,
    };
  }
}