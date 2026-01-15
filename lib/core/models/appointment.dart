// lib/core/models/appointment.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an appointment in the system
/// This model handles the complexity of severity-based scheduling
class Appointment {
  final String id;
  final String appointmentNumber;
  
  // Patient Information
  final String patientId;
  final String patientName;
  
  // Doctor Information  
  final String doctorId;
  final String doctorName;
  final String doctorSpecialization;
  
  // Date and Time - We store these separately because:
  // - appointmentDate is a timestamp for queries
  // - appointmentTime is a readable string for display
  // - timeSlot groups times into morning/afternoon/evening for preference matching
  final DateTime appointmentDate;
  final String appointmentTime;
  final String timeSlot; // "morning", "afternoon", "evening"
  final int duration; // minutes
  
  // Patient Preferences - These help us understand what the patient wanted
  final String preferredTimeInterval;
  final int preferredIntervalOrder;
  
  // Severity Classification - The heart of the scheduling algorithm
  // severityClass determines which slots a patient can access
  // severityScore is used for ordering within the same class
  final String severityClass; // "healthy", "needs_checkup", "severe", "never_visited"
  final int severityScore; // 0-10
  final String? classifiedBy; // which doctor made the classification
  final DateTime? classifiedAt;
  
  // Status - Tracks the appointment lifecycle
  final String status; // "scheduled", "confirmed", "completed", "cancelled", "no_show"
  final String confirmationStatus; // "pending", "confirmed", "declined"
  final DateTime? confirmationDate;
  
  // Scheduling Information - How was this appointment created?
  final bool isSuggested; // did the system suggest this slot?
  final bool isPatientSelected; // or did patient choose a different time?
  final String scheduledBy; // "system", "patient", "staff"
  
  // Additional Information
  final String reason;
  final String notes;
  final List<String> symptoms;
  
  // Metadata
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;

  Appointment({
    required this.id,
    required this.appointmentNumber,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialization,
    required this.appointmentDate,
    required this.appointmentTime,
    required this.timeSlot,
    this.duration = 30,
    required this.preferredTimeInterval,
    this.preferredIntervalOrder = 1,
    required this.severityClass,
    this.severityScore = 5,
    this.classifiedBy,
    this.classifiedAt,
    this.status = 'scheduled',
    this.confirmationStatus = 'pending',
    this.confirmationDate,
    this.isSuggested = false,
    this.isPatientSelected = true,
    this.scheduledBy = 'patient',
    this.reason = '',
    this.notes = '',
    this.symptoms = const [],
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
  });

  /// Creates an Appointment from a Firestore document
  /// This is called when we fetch data from the database
  factory Appointment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Appointment(
      id: doc.id,
      appointmentNumber: data['appointmentNumber'] ?? '',
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? '',
      doctorId: data['doctorId'] ?? '',
      doctorName: data['doctorName'] ?? '',
      doctorSpecialization: data['doctorSpecialization'] ?? '',
      
      // Firestore timestamps need to be converted to DateTime
      appointmentDate: (data['appointmentDate'] as Timestamp).toDate(),
      appointmentTime: data['appointmentTime'] ?? '',
      timeSlot: data['timeSlot'] ?? 'morning',
      duration: data['duration'] ?? 30,
      
      preferredTimeInterval: data['preferredTimeInterval'] ?? 'morning',
      preferredIntervalOrder: data['preferredIntervalOrder'] ?? 1,
      
      severityClass: data['severityClass'] ?? 'healthy',
      severityScore: data['severityScore'] ?? 5,
      classifiedBy: data['classifiedBy'],
      classifiedAt: data['classifiedAt'] != null 
          ? (data['classifiedAt'] as Timestamp).toDate() 
          : null,
      
      status: data['status'] ?? 'scheduled',
      confirmationStatus: data['confirmationStatus'] ?? 'pending',
      confirmationDate: data['confirmationDate'] != null
          ? (data['confirmationDate'] as Timestamp).toDate()
          : null,
      
      isSuggested: data['isSuggested'] ?? false,
      isPatientSelected: data['isPatientSelected'] ?? true,
      scheduledBy: data['scheduledBy'] ?? 'patient',
      
      reason: data['reason'] ?? '',
      notes: data['notes'] ?? '',
      symptoms: List<String>.from(data['symptoms'] ?? []),
      
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      createdBy: data['createdBy'] ?? '',
    );
  }

  /// Converts the Appointment to a Map for Firestore
  /// This is called when we save data to the database
  Map<String, dynamic> toFirestore() {
    return {
      'appointmentNumber': appointmentNumber,
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'doctorSpecialization': doctorSpecialization,
      
      // DateTime objects are automatically converted to Firestore Timestamps
      'appointmentDate': Timestamp.fromDate(appointmentDate),
      'appointmentTime': appointmentTime,
      'timeSlot': timeSlot,
      'duration': duration,
      
      'preferredTimeInterval': preferredTimeInterval,
      'preferredIntervalOrder': preferredIntervalOrder,
      
      'severityClass': severityClass,
      'severityScore': severityScore,
      'classifiedBy': classifiedBy,
      'classifiedAt': classifiedAt != null ? Timestamp.fromDate(classifiedAt!) : null,
      
      'status': status,
      'confirmationStatus': confirmationStatus,
      'confirmationDate': confirmationDate != null ? Timestamp.fromDate(confirmationDate!) : null,
      
      'isSuggested': isSuggested,
      'isPatientSelected': isPatientSelected,
      'scheduledBy': scheduledBy,
      
      'reason': reason,
      'notes': notes,
      'symptoms': symptoms,
      
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'createdBy': createdBy,
    };
  }

  /// Creates a copy of this Appointment with some fields changed
  /// This is useful when updating an appointment
  Appointment copyWith({
    String? appointmentNumber,
    String? patientId,
    String? patientName,
    String? doctorId,
    String? doctorName,
    String? doctorSpecialization,
    DateTime? appointmentDate,
    String? appointmentTime,
    String? timeSlot,
    int? duration,
    String? preferredTimeInterval,
    int? preferredIntervalOrder,
    String? severityClass,
    int? severityScore,
    String? classifiedBy,
    DateTime? classifiedAt,
    String? status,
    String? confirmationStatus,
    DateTime? confirmationDate,
    bool? isSuggested,
    bool? isPatientSelected,
    String? scheduledBy,
    String? reason,
    String? notes,
    List<String>? symptoms,
    DateTime? updatedAt,
  }) {
    return Appointment(
      id: id,
      appointmentNumber: appointmentNumber ?? this.appointmentNumber,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      doctorSpecialization: doctorSpecialization ?? this.doctorSpecialization,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      appointmentTime: appointmentTime ?? this.appointmentTime,
      timeSlot: timeSlot ?? this.timeSlot,
      duration: duration ?? this.duration,
      preferredTimeInterval: preferredTimeInterval ?? this.preferredTimeInterval,
      preferredIntervalOrder: preferredIntervalOrder ?? this.preferredIntervalOrder,
      severityClass: severityClass ?? this.severityClass,
      severityScore: severityScore ?? this.severityScore,
      classifiedBy: classifiedBy ?? this.classifiedBy,
      classifiedAt: classifiedAt ?? this.classifiedAt,
      status: status ?? this.status,
      confirmationStatus: confirmationStatus ?? this.confirmationStatus,
      confirmationDate: confirmationDate ?? this.confirmationDate,
      isSuggested: isSuggested ?? this.isSuggested,
      isPatientSelected: isPatientSelected ?? this.isPatientSelected,
      scheduledBy: scheduledBy ?? this.scheduledBy,
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      symptoms: symptoms ?? this.symptoms,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      createdBy: createdBy,
    );
  }
}