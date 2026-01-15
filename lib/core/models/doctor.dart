// lib/core/models/doctor.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Doctor {
  final String id;
  final String uid;
  final String fullName;
  final String specialization;
  final String department;
  final String email;
  final String phoneNumber;
  final String licenseNumber;
  final int yearsOfExperience;
  final String bio;
  final String profileImageUrl;
  final bool isAvailable;
  final double rating;
  final int totalAppointments;
  final Map<String, Map<String, String>> workingHours;
  final DateTime createdAt;
  final DateTime updatedAt;

  Doctor({
    required this.id,
    required this.uid,
    required this.fullName,
    required this.specialization,
    required this.department,
    required this.email,
    required this.phoneNumber,
    required this.licenseNumber,
    this.yearsOfExperience = 0,
    this.bio = '',
    this.profileImageUrl = '',
    this.isAvailable = true,
    this.rating = 0.0,
    this.totalAppointments = 0,
    this.workingHours = const {},
    required this.createdAt,
    required this.updatedAt,
  });

  factory Doctor.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Doctor(
      id: doc.id,
      uid: data['uid'] ?? '',
      fullName: data['fullName'] ?? '',
      specialization: data['specialization'] ?? '',
      department: data['department'] ?? '',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      licenseNumber: data['licenseNumber'] ?? '',
      yearsOfExperience: data['yearsOfExperience'] ?? 0,
      bio: data['bio'] ?? '',
      profileImageUrl: data['profileImageUrl'] ?? '',
      isAvailable: data['isAvailable'] ?? true,
      rating: (data['rating'] ?? 0).toDouble(),
      totalAppointments: data['totalAppointments'] ?? 0,
      workingHours: data['workingHours'] != null
          ? Map<String, Map<String, String>>.from(
              (data['workingHours'] as Map).map(
                (key, value) => MapEntry(
                  key.toString(),
                  Map<String, String>.from(value as Map),
                ),
              ),
            )
          : {},
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'fullName': fullName,
      'specialization': specialization,
      'department': department,
      'email': email,
      'phoneNumber': phoneNumber,
      'licenseNumber': licenseNumber,
      'yearsOfExperience': yearsOfExperience,
      'bio': bio,
      'profileImageUrl': profileImageUrl,
      'isAvailable': isAvailable,
      'rating': rating,
      'totalAppointments': totalAppointments,
      'workingHours': workingHours,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
} 