// lib/core/services/lab_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/patient_lab_result.dart';
import 'ai_service.dart';

class LabService {
  final CollectionReference _labResultsCollection =
      FirebaseFirestore.instance.collection('patientLabResults');

  /// Get all lab results for a patient
  Stream<List<PatientLabResult>> getPatientLabResults(String patientId) {
    return _labResultsCollection
        .where('patientId', isEqualTo: patientId)
        .orderBy('scheduledDate', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => PatientLabResult.fromFirestore(doc))
          .toList();
    });
  }

  /// Get a single lab result by ID
  Future<PatientLabResult?> getLabResultById(String resultId) async {
    try {
      final doc = await _labResultsCollection.doc(resultId).get();
      if (!doc.exists) return null;
      return PatientLabResult.fromFirestore(doc);
    } catch (e) {
      print('Error getting lab result: $e');
      rethrow;
    }
  }

  /// Generate AI explanation for a lab result
  Future<void> generateAIExplanation(String resultId) async {
    try {
      final result = await getLabResultById(resultId);
      if (result == null) return;

      // Build prompt from all result parameters
      String promptParameters = '';
      result.results.forEach((parameter, data) {
        promptParameters += '$parameter: ${data['value']} ${data['unit']}, ';
      });

      final explanation = await AIService.getLabResultExplanation(
        testName: result.testName,
        testValue: promptParameters,
        referenceRange: 'See individual parameters',
        unit: '',
      );

      // Update the result with AI explanation
      await _labResultsCollection.doc(resultId).update({
        'aiExplanation': explanation,
        'aiGeneratedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error generating AI explanation: $e');
      rethrow;
    }
  }

  /// Update lab result with test results
  Future<void> updateLabResults(
    String resultId,
    Map<String, Map<String, dynamic>> results,
  ) async {
    try {
      await _labResultsCollection.doc(resultId).update({
        'results': results,
        'status': 'completed',
        'completedDate': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating lab results: $e');
      rethrow;
    }
  }
}