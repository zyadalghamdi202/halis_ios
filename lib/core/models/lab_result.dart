// lib/core/models/lab_result.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class LabResult {
  final String id;
  final String testName;
  final String testValue;
  final String unit;
  final String referenceRange;
  final String status; // 'Pending', 'Complete'
  final DateTime scheduledDate;
  final String scheduledTime;

  LabResult({
    required this.id,
    required this.testName,
    required this.testValue,
    required this.unit,
    required this.referenceRange,
    required this.status,
    required this.scheduledDate,
    required this.scheduledTime,
  });

  factory LabResult.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LabResult(
      id: doc.id,
      testName: data['testName'] as String? ?? '',
      testValue: data['testValue'] as String? ?? '',
      unit: data['unit'] as String? ?? '',
      referenceRange: data['referenceRange'] as String? ?? '',
      status: data['status'] as String? ?? 'Pending',
      scheduledDate: data['scheduledDate'] is Timestamp
          ? (data['scheduledDate'] as Timestamp).toDate()
          : DateTime.parse(data['scheduledDate'] as String? ?? DateTime.now().toIso8601String()),
      scheduledTime: data['scheduledTime'] as String? ?? '',
    );
  }

  factory LabResult.fromJson(Map<String, dynamic> json) {
    return LabResult(
      id: json['id'] as String? ?? '',
      testName: json['testName'] as String? ?? '',
      testValue: json['testValue'] as String? ?? '',
      unit: json['unit'] as String? ?? '',
      referenceRange: json['referenceRange'] as String? ?? '',
      status: json['status'] as String? ?? 'Pending',
      scheduledDate: json['scheduledDate'] is String
          ? DateTime.parse(json['scheduledDate'] as String)
          : (json['scheduledDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      scheduledTime: json['scheduledTime'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'testName': testName,
      'testValue': testValue,
      'unit': unit,
      'referenceRange': referenceRange,
      'status': status,
      'scheduledDate': scheduledDate.toIso8601String(),
      'scheduledTime': scheduledTime,
    };
  }

  Map<String, dynamic> toFirestore() {
    return {
      'testName': testName,
      'testValue': testValue,
      'unit': unit,
      'referenceRange': referenceRange,
      'status': status,
      'scheduledDate': Timestamp.fromDate(scheduledDate),
      'scheduledTime': scheduledTime,
    };
  }
}
