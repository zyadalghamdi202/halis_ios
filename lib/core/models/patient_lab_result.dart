// lib/core/models/patient_lab_result.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a lab test result for a patient
/// This model is flexible to accommodate different test types
class PatientLabResult {
  final String id;
  final String resultNumber;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  
  // Test Information
  final String labTestId;
  final String testCode;
  final String testName;
  final String testCategory;
  
  // Scheduling
  final DateTime orderedDate;
  final DateTime scheduledDate;
  final String scheduledTime;
  final DateTime? completedDate;
  
  // Status
  final String status; // "ordered", "scheduled", "collected", "processing", "completed", "cancelled"
  
  // Results - This is a flexible structure that can hold any test parameters
  // For CBC: {"hemoglobin": {"value": 14.5, "unit": "g/dL", "isNormal": true}, ...}
  // For Lipid: {"cholesterol": {"value": 180, "unit": "mg/dL", "isNormal": true}, ...}
  final Map<String, Map<String, dynamic>> results;
  
  // AI Analysis
  final String aiExplanation;
  final DateTime? aiGeneratedAt;
  final String interpretationSummary;
  final List<String> recommendations;
  final List<String> flaggedAbnormalities;
  
  // Documents
  final String reportUrl;
  final List<String> attachments;
  
  // Metadata
  final String notes;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  PatientLabResult({
    required this.id,
    required this.resultNumber,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.labTestId,
    required this.testCode,
    required this.testName,
    required this.testCategory,
    required this.orderedDate,
    required this.scheduledDate,
    required this.scheduledTime,
    this.completedDate,
    this.status = 'ordered',
    this.results = const {},
    this.aiExplanation = '',
    this.aiGeneratedAt,
    this.interpretationSummary = '',
    this.recommendations = const [],
    this.flaggedAbnormalities = const [],
    this.reportUrl = '',
    this.attachments = const [],
    this.notes = '',
    this.verifiedBy,
    this.verifiedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PatientLabResult.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return PatientLabResult(
      id: doc.id,
      resultNumber: data['resultNumber'] ?? '',
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? '',
      doctorId: data['doctorId'] ?? '',
      doctorName: data['doctorName'] ?? '',
      labTestId: data['labTestId'] ?? '',
      testCode: data['testCode'] ?? '',
      testName: data['testName'] ?? '',
      testCategory: data['testCategory'] ?? '',
      orderedDate: (data['orderedDate'] as Timestamp).toDate(),
      scheduledDate: (data['scheduledDate'] as Timestamp).toDate(),
      scheduledTime: data['scheduledTime'] ?? '',
      completedDate: data['completedDate'] != null
          ? (data['completedDate'] as Timestamp).toDate()
          : null,
      status: data['status'] ?? 'ordered',
      results: data['results'] != null
          ? Map<String, Map<String, dynamic>>.from(
              (data['results'] as Map).map(
                (key, value) => MapEntry(
                  key.toString(),
                  Map<String, dynamic>.from(value as Map),
                ),
              ),
            )
          : {},
      aiExplanation: data['aiExplanation'] ?? '',
      aiGeneratedAt: data['aiGeneratedAt'] != null
          ? (data['aiGeneratedAt'] as Timestamp).toDate()
          : null,
      interpretationSummary: data['interpretationSummary'] ?? '',
      recommendations: List<String>.from(data['recommendations'] ?? []),
      flaggedAbnormalities: List<String>.from(data['flaggedAbnormalities'] ?? []),
      reportUrl: data['reportUrl'] ?? '',
      attachments: List<String>.from(data['attachments'] ?? []),
      notes: data['notes'] ?? '',
      verifiedBy: data['verifiedBy'],
      verifiedAt: data['verifiedAt'] != null
          ? (data['verifiedAt'] as Timestamp).toDate()
          : null,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'resultNumber': resultNumber,
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'labTestId': labTestId,
      'testCode': testCode,
      'testName': testName,
      'testCategory': testCategory,
      'orderedDate': Timestamp.fromDate(orderedDate),
      'scheduledDate': Timestamp.fromDate(scheduledDate),
      'scheduledTime': scheduledTime,
      'completedDate': completedDate != null ? Timestamp.fromDate(completedDate!) : null,
      'status': status,
      'results': results,
      'aiExplanation': aiExplanation,
      'aiGeneratedAt': aiGeneratedAt != null ? Timestamp.fromDate(aiGeneratedAt!) : null,
      'interpretationSummary': interpretationSummary,
      'recommendations': recommendations,
      'flaggedAbnormalities': flaggedAbnormalities,
      'reportUrl': reportUrl,
      'attachments': attachments,
      'notes': notes,
      'verifiedBy': verifiedBy,
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Helper method to get a single result parameter value
  double? getResultValue(String parameterName) {
    if (results.containsKey(parameterName)) {
      return (results[parameterName]!['value'] as num?)?.toDouble();
    }
    return null;
  }

  /// Helper method to check if a parameter is normal
  bool isParameterNormal(String parameterName) {
    if (results.containsKey(parameterName)) {
      return results[parameterName]!['isNormal'] as bool? ?? true;
    }
    return true;
  }

  PatientLabResult copyWith({
    String? status,
    Map<String, Map<String, dynamic>>? results,
    String? aiExplanation,
    DateTime? aiGeneratedAt,
    String? interpretationSummary,
    List<String>? recommendations,
    List<String>? flaggedAbnormalities,
    DateTime? completedDate,
    String? verifiedBy,
    DateTime? verifiedAt,
  }) {
    return PatientLabResult(
      id: id,
      resultNumber: resultNumber,
      patientId: patientId,
      patientName: patientName,
      doctorId: doctorId,
      doctorName: doctorName,
      labTestId: labTestId,
      testCode: testCode,
      testName: testName,
      testCategory: testCategory,
      orderedDate: orderedDate,
      scheduledDate: scheduledDate,
      scheduledTime: scheduledTime,
      completedDate: completedDate ?? this.completedDate,
      status: status ?? this.status,
      results: results ?? this.results,
      aiExplanation: aiExplanation ?? this.aiExplanation,
      aiGeneratedAt: aiGeneratedAt ?? this.aiGeneratedAt,
      interpretationSummary: interpretationSummary ?? this.interpretationSummary,
      recommendations: recommendations ?? this.recommendations,
      flaggedAbnormalities: flaggedAbnormalities ?? this.flaggedAbnormalities,
      reportUrl: reportUrl,
      attachments: attachments,
      notes: notes,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}