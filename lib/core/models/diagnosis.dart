// lib/core/models/diagnosis.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a diagnosis record for a patient
/// Created when doctor examines and diagnoses a patient
class Diagnosis {
  final String id;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String appointmentId;
  final String diagnosis;
  final List<String> symptoms;
  final String treatment;
  final String notes;
  final String severity;
  final bool followUpRequired;
  final int? followUpDays;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;

  Diagnosis({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.appointmentId,
    required this.diagnosis,
    this.symptoms = const [],
    required this.treatment,
    this.notes = '',
    required this.severity,
    this.followUpRequired = false,
    this.followUpDays,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
  });

  /// Convert Diagnosis to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'appointmentId': appointmentId,
      'diagnosis': diagnosis,
      'symptoms': symptoms,
      'treatment': treatment,
      'notes': notes,
      'severity': severity,
      'followUpRequired': followUpRequired,
      'followUpDays': followUpDays,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'createdBy': createdBy,
    };
  }

  /// Create Diagnosis from Firestore document
  factory Diagnosis.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Diagnosis(
      id: doc.id,
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? '',
      doctorId: data['doctorId'] ?? '',
      doctorName: data['doctorName'] ?? '',
      appointmentId: data['appointmentId'] ?? '',
      diagnosis: data['diagnosis'] ?? '',
      symptoms: List<String>.from(data['symptoms'] ?? []),
      treatment: data['treatment'] ?? '',
      notes: data['notes'] ?? '',
      severity: data['severity'] ?? 'healthy',
      followUpRequired: data['followUpRequired'] ?? false,
      followUpDays: data['followUpDays'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      createdBy: data['createdBy'] ?? '',
    );
  }

  /// Create a copy with modified fields
  Diagnosis copyWith({
    String? id,
    String? patientId,
    String? patientName,
    String? doctorId,
    String? doctorName,
    String? appointmentId,
    String? diagnosis,
    List<String>? symptoms,
    String? treatment,
    String? notes,
    String? severity,
    bool? followUpRequired,
    int? followUpDays,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
  }) {
    return Diagnosis(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      appointmentId: appointmentId ?? this.appointmentId,
      diagnosis: diagnosis ?? this.diagnosis,
      symptoms: symptoms ?? this.symptoms,
      treatment: treatment ?? this.treatment,
      notes: notes ?? this.notes,
      severity: severity ?? this.severity,
      followUpRequired: followUpRequired ?? this.followUpRequired,
      followUpDays: followUpDays ?? this.followUpDays,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  @override
  String toString() => 'Diagnosis(id: $id, patient: $patientName, diagnosis: $diagnosis)';
}
