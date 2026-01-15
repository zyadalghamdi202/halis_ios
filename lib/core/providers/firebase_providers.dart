// lib/core/providers/firebase_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod/riverpod.dart';
import '../services/firebase_service.dart' as firebase;
import '../services/firebase_service.dart' show Appointment, Patient, Doctor;
import '../models/lab_result.dart';

// Firebase Service Provider
final firebaseServiceProvider = Provider<firebase.FirebaseService>((ref) {
  return firebase.FirebaseService();
});

// ============ APPOINTMENTS PROVIDERS ============

/// Stream provider for all appointments
final appointmentsProvider = StreamProvider<List<Appointment>>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.getAppointments();
});

/// Stream provider for appointments by doctor
final appointmentsByDoctorProvider = 
    StreamProvider.family<List<Appointment>, String>((ref, doctorId) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.getAppointmentsByDoctor(doctorId);
});

/// Stream provider for appointments by patient
final appointmentsByPatientProvider = 
    StreamProvider.family<List<Appointment>, String>((ref, patientId) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.getAppointmentsByPatient(patientId);
});

/// Stream provider for appointments by date range
final appointmentsByDateRangeProvider = StreamProvider.family<
    List<Appointment>, 
    ({DateTime startDate, DateTime endDate})
>((ref, params) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.getAppointmentsByDateRange(
    params.startDate,
    params.endDate,
  );
});

/// Appointment stats provider
final appointmentStatsProvider = 
    FutureProvider.family<Map<String, int>, String>((ref, doctorId) async {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return await firebaseService.getAppointmentStats(doctorId);
});

// ============ PATIENTS PROVIDERS ============

/// Stream provider for all patients
final patientsProvider = StreamProvider<List<Patient>>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.getPatients();
});

/// Future provider for single patient
final patientProvider = 
    FutureProvider.family<Patient?, String>((ref, patientId) async {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return await firebaseService.getPatient(patientId);
});

/// Stream provider for searching patients
final searchPatientsProvider = 
    StreamProvider.family<List<Patient>, String>((ref, query) {
  if (query.isEmpty) {
    return ref.watch(patientsProvider.stream);
  }
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.searchPatients(query);
});

// ============ DOCTORS PROVIDERS ============

/// Stream provider for all doctors
final doctorsProvider = StreamProvider<List<firebase.Doctor>>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.getDoctors();
});

/// Future provider for single doctor
final doctorProvider = 
    FutureProvider.family<firebase.Doctor?, String>((ref, doctorId) async {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return await firebaseService.getDoctor(doctorId);
});

// ============ LAB RESULTS PROVIDERS ============

/// Stream provider for lab results by patient
final labResultsByPatientProvider = 
    StreamProvider.family<List<LabResult>, String>((ref, patientId) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.getLabResultsByPatient(patientId);
});

// ============ UI STATE PROVIDERS ============

/// Selected date filter provider
final selectedDateFilterProvider = StateProvider<String>((ref) => 'Today');

/// Selected status filter provider
final selectedStatusFilterProvider = StateProvider<String>((ref) => 'All');

/// Search query provider
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Current user role provider (Doctor, Lab Tech, Admin)
final currentUserRoleProvider = StateProvider<String>((ref) => 'Doctor');

/// Current doctor ID provider
final currentDoctorIdProvider = StateProvider<String>((ref) => 'doctor1');

// ============ FILTERED DATA PROVIDERS ============

/// Filtered appointments based on date and status
final filteredAppointmentsProvider = Provider<AsyncValue<List<Appointment>>>((ref) {
  final appointmentsAsync = ref.watch(appointmentsProvider);
  final dateFilter = ref.watch(selectedDateFilterProvider);
  final statusFilter = ref.watch(selectedStatusFilterProvider);
  final searchQuery = ref.watch(searchQueryProvider);

  return appointmentsAsync.whenData((appointments) {
    var filtered = appointments;

    // Filter by date
    final now = DateTime.now();
    switch (dateFilter) {
      case 'Today':
        filtered = filtered.where((apt) {
          final aptDate = apt.dateTime;
          return aptDate.year == now.year &&
                 aptDate.month == now.month &&
                 aptDate.day == now.day;
        }).toList();
        break;
      case 'Tomorrow':
        final tomorrow = now.add(const Duration(days: 1));
        filtered = filtered.where((apt) {
          final aptDate = apt.dateTime;
          return aptDate.year == tomorrow.year &&
                 aptDate.month == tomorrow.month &&
                 aptDate.day == tomorrow.day;
        }).toList();
        break;
      case 'This Week':
        final weekEnd = now.add(const Duration(days: 7));
        filtered = filtered.where((apt) {
          return apt.dateTime.isAfter(now) && apt.dateTime.isBefore(weekEnd);
        }).toList();
        break;
    }

    // Filter by status
    if (statusFilter != 'All') {
      filtered = filtered.where((apt) => apt.status == statusFilter).toList();
    }

    // Filter by search query
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((apt) {
        return apt.patientName.toLowerCase().contains(searchQuery.toLowerCase()) ||
               apt.patientId.toLowerCase().contains(searchQuery.toLowerCase());
      }).toList();
    }

    return filtered;
  });
});

/// Filtered patients based on search
final filteredPatientsProvider = StreamProvider<List<Patient>>((ref) {
  final searchQuery = ref.watch(searchQueryProvider);
  
  if (searchQuery.isEmpty) {
    return ref.watch(patientsProvider.stream);
  }
  
  return ref.watch(searchPatientsProvider(searchQuery));
});