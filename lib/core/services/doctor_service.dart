// lib/core/services/doctor_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/doctor.dart';

class DoctorService {
  final CollectionReference _doctorsCollection =
      FirebaseFirestore.instance.collection('users');

  /// Get all available doctors
  Stream<List<Doctor>> getAllDoctors() {
    return _doctorsCollection
        .where('role', isEqualTo: 'doctor')
        .orderBy('fullName')
        .snapshots()
        .map((snapshot) {
      final doctors = snapshot.docs.map((doc) => Doctor.fromFirestore(doc)).toList();
      // Remove duplicates by uid (not by document ID)
      // This prevents showing the same doctor multiple times if they have multiple doctor records
      final seen = <String>{};
      return doctors.where((doctor) => seen.add(doctor.uid)).toList();
    })
        .distinct();
  }

  /// Get doctors by specialization
  Stream<List<Doctor>> getDoctorsBySpecialization(String specialization) {
    return _doctorsCollection
        .where('role', isEqualTo: 'doctor')
        .where('specialization', isEqualTo: specialization)
        .orderBy('fullName')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Doctor.fromFirestore(doc)).toList();
    });
  }

  /// Get a single doctor by ID (doctors collection document ID)
  Future<Doctor?> getDoctorById(String doctorId) async {
    try {
      final doc = await _doctorsCollection.doc(doctorId).get();
      if (!doc.exists) return null;
      return Doctor.fromFirestore(doc);
    } catch (e) {
      print('Error getting doctor: $e');
      rethrow;
    }
  }

  /// Get a single doctor by uid (Firebase Auth UID)
  /// This is used when navigating from the doctor list (which passes uid)
  Future<Doctor?> getDoctorByuid(String uid) async {
    try {
      final snapshot = await _doctorsCollection
          .where('uid', isEqualTo: uid)
          .limit(1)
          .get();
      
      if (snapshot.docs.isEmpty) {
        print('No doctor found with uid: $uid');
        return null;
      }
      
      return Doctor.fromFirestore(snapshot.docs.first);
    } catch (e) {
      print('Error getting doctor by uid: $e');
      rethrow;
    }
  }

  /// Search doctors by name or specialization
  Future<List<Doctor>> searchDoctors(String searchQuery) async {
    try {
      final snapshot = await _doctorsCollection
          .where('role', isEqualTo: 'doctor')
          .get();

      final doctors = snapshot.docs
          .map((doc) => Doctor.fromFirestore(doc))
          .where((doctor) =>
              doctor.fullName.toLowerCase().contains(searchQuery.toLowerCase()) ||
              doctor.specialization.toLowerCase().contains(searchQuery.toLowerCase()))
          .toList();

      return doctors;
    } catch (e) {
      print('Error searching doctors: $e');
      rethrow;
    }
  }
}