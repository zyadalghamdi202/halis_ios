// lib/core/utils/seed_database.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// This script populates your Firestore database with sample data
/// Run it ONCE to create 10 sample records for each collection
class DatabaseSeeder {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Store created IDs to link related data
  final List<String> patientIds = [];
  final List<String> doctorIds = [];
  final List<Map<String, dynamic>> doctorDetails = [];

  /// Main method - call this to populate everything
  Future<void> seedDatabase() async {
    try {
      print('🌱 Starting database seeding...');
      
      // Step 1: Create users with authentication
      await _createUsers();
      print('✅ Created 10 users with authentication');
      
      // Step 2: Create doctor profiles
      await _createDoctors();
      print('✅ Created 5 doctor profiles');
      
      // Step 3: Create appointment slots (next 30 days)
      await _createAppointmentSlots();
      print('✅ Created appointment slots for next 30 days with extended time coverage');
      
      // Step 4: Create appointments (30+ days, past and future)
      await _createAppointments();
      print('✅ Created 35+ appointments for 30 days (with diagnoses & lab tests)');
      
      // Step 5: Create lab test results
      await _createLabResults();
      print('✅ Created 40+ lab test results with AI explanations');

      // Step 6: Create lab technicians
      await _createLabTechnicians();
      print('✅ Created 5 lab technicians with specializations');

      // Step 7: Create admins
      await _createAdmins();
      print('✅ Created 3 admin accounts (1 super admin, 2 admins)');
      
      print('🎉 Database seeding completed successfully!');
      print('📝 Login credentials created:');
      print('   Patients: patient1@halis.com to patient5@halis.com (role: patient)');
      print('   Doctors: doctor1@halis.com to doctor5@halis.com (role: doctor)');
      print('   Lab Techs: labtech0@halis.com to labtech4@halis.com (role: lab_technician)');
      print('   Admins: admin0@halis.com (role: admin, level: super_admin), admin1@halis.com, admin2@halis.com (role: admin)');
      print('   Password for all: password123');
      print('\n📊 Data Summary:');
      print('   • 5 Doctors with 30-day schedule (22 time slots per day)');
      print('   • 30+ Appointments (past, current, and future)');
      print('   • 15+ Diagnoses with treatment plans');
      print('   • 25+ Lab Test Requests');
      print('   • 40+ Lab Test Results with AI analysis');
      print('   • 5 Lab Technicians with specializations');
      print('   • 3 Admin accounts (1 super admin, 2 standard admins)');
      print('   • Realistic medical history and patient data');
      
    } catch (e) {
      print('❌ Error seeding database: $e');
      rethrow;
    }
  }

  /// Step 1: Create users with Firebase Authentication
  Future<void> _createUsers() async {
    // Create 5 patient accounts
    for (int i = 1; i <= 5; i++) {
      try {
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: 'patient$i@halis.com',
          password: 'password123',
        );
        
        final uid = userCredential.user!.uid;
        patientIds.add(uid);

        // Create user document in Firestore
        await _firestore.collection('users').doc(uid).set({
          'uid': uid,
          'email': 'patient$i@halis.com',
          'fullName': 'Patient ${_getArabicName(i)}',
          'phoneNumber': '+96650${1000000 + i}',
          'role': 'patient',
          'medicalRecordNumber': 'MRN-2024-${1000 + i}',
          'dateOfBirth': Timestamp.fromDate(
            DateTime(1980 + i, i, 15),
          ),
          'gender': i % 2 == 0 ? 'male' : 'female',
          'address': 'Jeddah, Saudi Arabia',
          'emergencyContact': {
            'name': 'Emergency Contact $i',
            'phone': '+96650${2000000 + i}',
            'relationship': 'Spouse',
          },
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        if (e.toString().contains('email-already-in-use')) {
          print('User patient$i@halis.com already exists, retrieving existing user...');
          // Get existing user ID from Firestore by querying users collection
          try {
            final query = await _firestore
                .collection('users')
                .where('email', isEqualTo: 'patient$i@halis.com')
                .limit(1)
                .get();
            if (query.docs.isNotEmpty) {
              patientIds.add(query.docs.first.id);
            }
          } catch (queryError) {
            print('Could not retrieve existing patient: $queryError');
          }
        }
      }
    }

    // Create 5 doctor accounts
    for (int i = 1; i <= 5; i++) {
      try {
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: 'doctor$i@halis.com',
          password: 'password123',
        );
        
        final uid = userCredential.user!.uid;

        await _firestore.collection('users').doc(uid).set({
          'uid': uid,
          'email': 'doctor$i@halis.com',
          'fullName': 'Dr. ${_getDoctorName(i)}',
          'phoneNumber': '+96650${3000000 + i}',
          'role': 'doctor',
          'specialization': _getSpecialization(i),
          'licenseNumber': 'SAU-DOC-${10000 + i}',
          'department': _getDepartment(i),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        doctorIds.add(uid);
        doctorDetails.add({
          'uid': uid,
          'fullName': 'Dr. ${_getDoctorName(i)}',
          'specialization': _getSpecialization(i),
          'department': _getDepartment(i),
        });
      } catch (e) {
        if (e.toString().contains('email-already-in-use')) {
          print('User doctor$i@halis.com already exists, retrieving existing user...');
          // Get existing user from Firestore by querying users collection
          try {
            final query = await _firestore
                .collection('users')
                .where('email', isEqualTo: 'doctor$i@halis.com')
                .limit(1)
                .get();
            if (query.docs.isNotEmpty) {
              final docData = query.docs.first.data();
              doctorIds.add(query.docs.first.id);
              doctorDetails.add({
                'uid': query.docs.first.id,
                'fullName': docData['fullName'] as String,
                'specialization': docData['specialization'] as String,
                'department': docData['department'] as String,
              });
            }
          } catch (queryError) {
            print('Could not retrieve existing doctor: $queryError');
          }
        }
      }
    }
  }

  /// Step 2: Create doctor profiles
  Future<void> _createDoctors() async {
    final specializations = [
      'Cardiologist',
      'Neurologist',
      'Orthopedist',
      'Dermatologist',
      'General Practitioner',
    ];

    final departments = [
      'Cardiology',
      'Neurology',
      'Orthopedics',
      'Dermatology',
      'General Medicine',
    ];

    for (int i = 0; i < doctorDetails.length; i++) {
      final doctorData = doctorDetails[i];
      
      await _firestore.collection('users').add({
        'uid': doctorData['uid'],
        'fullName': doctorData['fullName'],
        'specialization': specializations[i],
        'department': departments[i],
        'email': 'doctor${i + 1}@halis.com',
        'phoneNumber': '+96650${3000000 + i + 1}',
        'licenseNumber': 'SAU-DOC-${10000 + i + 1}',
        'yearsOfExperience': 10 + i * 2,
        'bio': 'Experienced ${specializations[i].toLowerCase()} with ${10 + i * 2} years of practice',
        'profileImageUrl': '',
        'isAvailable': true,
        'rating': 4.5 + (i * 0.1),
        'totalAppointments': 100 + i * 50,
        'workingHours': {
          'sunday': {'start': '09:00', 'end': '17:00'},
          'monday': {'start': '09:00', 'end': '17:00'},
          'tuesday': {'start': '09:00', 'end': '17:00'},
          'wednesday': {'start': '09:00', 'end': '17:00'},
          'thursday': {'start': '09:00', 'end': '17:00'},
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Step 3: Create appointment slots for next 30 days
  Future<void> _createAppointmentSlots() async {
    final now = DateTime.now();
    final timeSlots = [
      {'time': '08:00 AM', 'interval': 'morning'},
      {'time': '08:30 AM', 'interval': 'morning'},
      {'time': '09:00 AM', 'interval': 'morning'},
      {'time': '09:30 AM', 'interval': 'morning'},
      {'time': '10:00 AM', 'interval': 'morning'},
      {'time': '10:30 AM', 'interval': 'morning'},
      {'time': '11:00 AM', 'interval': 'morning'},
      {'time': '11:30 AM', 'interval': 'morning'},
      {'time': '01:00 PM', 'interval': 'afternoon'},
      {'time': '01:30 PM', 'interval': 'afternoon'},
      {'time': '02:00 PM', 'interval': 'afternoon'},
      {'time': '02:30 PM', 'interval': 'afternoon'},
      {'time': '03:00 PM', 'interval': 'afternoon'},
      {'time': '03:30 PM', 'interval': 'afternoon'},
      {'time': '04:00 PM', 'interval': 'afternoon'},
      {'time': '04:30 PM', 'interval': 'afternoon'},
      {'time': '05:30 PM', 'interval': 'evening'},
      {'time': '06:00 PM', 'interval': 'evening'},
      {'time': '06:30 PM', 'interval': 'evening'},
      {'time': '07:00 PM', 'interval': 'evening'},
      {'time': '07:30 PM', 'interval': 'evening'},
      {'time': '08:00 PM', 'interval': 'evening'},
    ];

    final severityClasses = ['severe', 'needs_checkup', 'healthy', 'any'];

    // Create slots for next 30 days for each doctor
    for (int doctorIndex = 0; doctorIndex < doctorIds.length; doctorIndex++) {
      final doctorId = doctorIds[doctorIndex];
      final doctorName = doctorDetails[doctorIndex]['fullName'];

      for (int day = 0; day < 30; day++) {
        final date = DateTime(
          now.year,
          now.month,
          now.day + day,
        );

        // Skip Fridays and Saturdays (weekend in Saudi Arabia)
        if (date.weekday == DateTime.friday || date.weekday == DateTime.saturday) {
          continue;
        }

        for (var slot in timeSlots) {
          // Assign severity classes to different slots
          String severityClass;
          if (slot['time'] == '09:00 AM' || slot['time'] == '10:00 AM') {
            severityClass = 'severe'; // Morning slots for severe cases
          } else if (slot['time'] == '02:00 PM' || slot['time'] == '03:00 PM') {
            severityClass = 'needs_checkup';
          } else if (slot['time'] == '11:00 AM' || slot['time'] == '04:00 PM') {
            severityClass = 'healthy';
          } else {
            severityClass = 'any'; // Evening slots for anyone
          }

          await _firestore.collection('appointmentSlots').add({
            'doctorId': doctorId,
            'doctorName': doctorName,
            'date': Timestamp.fromDate(date),
            'timeSlot': slot['time'],
            'timeInterval': slot['interval'],
            'isAvailable': true,
            'isReserved': false,
            'severityClass': severityClass,
            'priorityScore': severityClass == 'severe' ? 10 : 5,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    }
  }

  /// Step 4: Create sample appointments (30 days)
  Future<void> _createAppointments() async {
    final now = DateTime.now();
    final severityClasses = ['severe', 'needs_checkup', 'healthy', 'never_visited'];
    final reasons = [
      'Regular checkup',
      'Follow-up consultation',
      'New patient consultation',
      'Treatment review',
      'Test results discussion',
      'Prescription refill',
      'Chronic disease management',
      'Pre-operative evaluation',
    ];

    int appointmentCount = 1;

    // Create 35+ appointments spread across 30 days with rich data
    for (int day = -15; day <= 20; day++) {
      // Create varying appointments: 1-3 per day for diversity
      int appointmentsPerDay;
      if (day < -10) {
        appointmentsPerDay = 1;
      } else if (day < -5) {
        appointmentsPerDay = 2;
      } else if (day < 0) {
        appointmentsPerDay = 2;
      } else if (day <= 5) {
        appointmentsPerDay = 2;
      } else {
        appointmentsPerDay = 1;
      }
      
      for (int apt = 0; apt < appointmentsPerDay; apt++) {
        final patientId = patientIds[(appointmentCount - 1) % patientIds.length];
        final doctorId = doctorIds[(appointmentCount - 1) % doctorIds.length];
        final doctorName = doctorDetails[(appointmentCount - 1) % doctorDetails.length]['fullName'];
        final doctorSpec = doctorDetails[(appointmentCount - 1) % doctorDetails.length]['specialization'];

        // Determine status and severity based on date
        String status;
        String severity;
        bool hasDiagnosis = false;
        bool hasLabTest = false;

        if (day < -10) {
          status = 'completed';
          severity = severityClasses[appointmentCount % severityClasses.length];
          hasDiagnosis = true;
          hasLabTest = appointmentCount % 2 == 0; // 50% have lab tests
        } else if (day < -5) {
          status = 'completed';
          severity = severityClasses[appointmentCount % severityClasses.length];
          hasDiagnosis = true;
          hasLabTest = true; // Most have lab tests
        } else if (day < 0) {
          status = 'completed';
          severity = severityClasses[appointmentCount % severityClasses.length];
          hasDiagnosis = appointmentCount % 2 == 0;
          hasLabTest = appointmentCount % 3 == 0; // Some have pending lab tests
        } else if (day == 0 || day == 1) {
          status = appointmentCount % 3 == 0 ? 'checked-in' : 'confirmed';
          severity = severityClasses[appointmentCount % severityClasses.length];
          hasLabTest = appointmentCount % 4 == 0;
        } else {
          status = 'scheduled';
          severity = severityClasses[(appointmentCount + day) % severityClasses.length];
          hasLabTest = appointmentCount % 5 == 0;
        }

        final appointmentDate = DateTime(
          now.year,
          now.month,
          now.day + day,
          8 + (appointmentCount % 8),
        );

        // Get patient name from users collection
        final patientDoc = await _firestore.collection('users').doc(patientId).get();
        final patientName = patientDoc.data()?['fullName'] ?? 'Patient $appointmentCount';

        final appointmentDocRef = await _firestore.collection('appointments').add({
          'appointmentNumber': 'APT-2024-${1000 + appointmentCount}',
          'patientId': patientId,
          'patientName': patientName,
          'doctorId': doctorId,
          'doctorName': doctorName,
          'doctorSpecialization': doctorSpec,
          'appointmentDate': Timestamp.fromDate(appointmentDate),
          'appointmentTime': '${8 + (appointmentCount % 8)}:00 ${appointmentCount % 2 == 0 ? 'AM' : 'PM'}',
          'timeSlot': appointmentCount % 3 == 0 ? 'morning' : (appointmentCount % 3 == 1 ? 'afternoon' : 'evening'),
          'duration': 30,
          'preferredTimeInterval': appointmentCount % 3 == 0 ? 'morning' : (appointmentCount % 3 == 1 ? 'afternoon' : 'evening'),
          'preferredIntervalOrder': 1,
          'severityClass': severity,
          'severity': severity,
          'severityScore': (appointmentCount % 10) + 1,
          'classifiedBy': doctorId,
          'classifiedAt': status == 'scheduled' ? FieldValue.serverTimestamp() : Timestamp.fromDate(appointmentDate.subtract(Duration(hours: 2))),
          'status': status,
          'confirmationStatus': status == 'scheduled' ? 'pending' : 'confirmed',
          'confirmationDate': status != 'scheduled' ? FieldValue.serverTimestamp() : null,
          'checkedInAt': status == 'checked-in' || status == 'completed' ? Timestamp.fromDate(appointmentDate.add(Duration(minutes: 5))) : null,
          'completedAt': status == 'completed' ? Timestamp.fromDate(appointmentDate.add(Duration(hours: 1))) : null,
          'isSuggested': appointmentCount % 2 == 0,
          'isPatientSelected': appointmentCount % 2 != 0,
          'scheduledBy': appointmentCount % 3 == 0 ? 'system' : 'patient',
          'reason': reasons[appointmentCount % reasons.length],
          'notes': appointmentCount % 2 == 0 ? 'Follow-up required' : '',
          'symptoms': appointmentCount % 2 == 0 ? ['Headache', 'Fatigue', 'Dizziness'] : [],
          'medicalHistory': patientDoc.data()?['medicalHistory'] ?? 'No known allergies',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'createdBy': patientId,
        });

        // If this appointment should have a diagnosis (past completed appointments)
        if (hasDiagnosis && status == 'completed') {
          final diagnosisRef = await _firestore.collection('diagnoses').add({
            'patientId': patientId,
            'patientName': patientName,
            'doctorId': doctorId,
            'doctorName': doctorName,
            'appointmentId': appointmentDocRef.id,
            'diagnosis': _getRandomDiagnosis(appointmentCount),
            'symptoms': _getRandomSymptoms(appointmentCount),
            'treatment': _getRandomTreatment(appointmentCount),
            'notes': 'Prescribed medications and rest recommended',
            'severity': severity,
            'followUpRequired': appointmentCount % 3 == 0,
            'followUpDays': appointmentCount % 3 == 0 ? 7 + (appointmentCount % 7) : null,
            'createdAt': Timestamp.fromDate(appointmentDate.add(Duration(minutes: 30))),
            'updatedAt': Timestamp.fromDate(appointmentDate.add(Duration(minutes: 30))),
            'createdBy': doctorId,
          });

          // Update appointment with diagnosis reference
          await _firestore.collection('appointments').doc(appointmentDocRef.id).update({
            'diagnosisId': diagnosisRef.id,
          });
        }

        // Create lab test requests for appointments
        if (hasLabTest) {
          final testTypes = ['CBC', 'GLUCOSE', 'LIPID', 'KIDNEY', 'LIVER', 'THYROID'];
          final selectedTests = [testTypes[appointmentCount % testTypes.length]];
          
          // Add more tests based on appointment number
          if (appointmentCount % 3 == 0) {
            selectedTests.add(testTypes[(appointmentCount + 1) % testTypes.length]);
          }

          for (String testCode in selectedTests) {
            await _firestore.collection('labTestRequests').add({
              'requestNumber': 'LAB-REQ-${3000 + appointmentCount}',
              'appointmentId': appointmentDocRef.id,
              'patientId': patientId,
              'patientName': patientName,
              'doctorId': doctorId,
              'doctorName': doctorName,
              'testCode': testCode,
              'testName': _getTestName(testCode),
              'status': status == 'completed' ? 'completed' : (day < 0 ? 'processing' : 'scheduled'),
              'orderedDate': Timestamp.fromDate(appointmentDate),
              'scheduledDate': Timestamp.fromDate(appointmentDate.add(Duration(days: 1))),
              'completedDate': status == 'completed' ? Timestamp.fromDate(appointmentDate.add(Duration(days: 1, hours: 4))) : null,
              'priority': severity == 'severe' ? 'high' : 'normal',
              'notes': 'Ordered during appointment consultation',
              'instructions': 'Fasting required for blood tests. Schedule after 12:00 AM',
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }


        appointmentCount++;
      }
    }
  }

  /// Step 5: Create lab test results (40+ total, mix of statuses with diverse data)
  Future<void> _createLabResults() async {
    final now = DateTime.now();
    
    final testTypes = [
      {
        'code': 'CBC',
        'name': 'Complete Blood Count',
        'category': 'hematology',
        'results': {
          'hemoglobin': {'value': 14.5, 'unit': 'g/dL', 'isNormal': true},
          'wbc': {'value': 7500, 'unit': 'cells/mcL', 'isNormal': true},
          'platelets': {'value': 250000, 'unit': 'cells/mcL', 'isNormal': true},
        }
      },
      {
        'code': 'LIPID',
        'name': 'Lipid Profile',
        'category': 'biochemistry',
        'results': {
          'cholesterol': {'value': 180, 'unit': 'mg/dL', 'isNormal': true},
          'triglycerides': {'value': 120, 'unit': 'mg/dL', 'isNormal': true},
          'hdl': {'value': 55, 'unit': 'mg/dL', 'isNormal': true},
          'ldl': {'value': 100, 'unit': 'mg/dL', 'isNormal': true},
        }
      },
      {
        'code': 'KIDNEY',
        'name': 'Kidney Function Test',
        'category': 'biochemistry',
        'results': {
          'creatinine': {'value': 0.9, 'unit': 'mg/dL', 'isNormal': true},
          'bun': {'value': 15, 'unit': 'mg/dL', 'isNormal': true},
          'uricAcid': {'value': 5.5, 'unit': 'mg/dL', 'isNormal': true},
        }
      },
      {
        'code': 'LIVER',
        'name': 'Liver Function Test',
        'category': 'biochemistry',
        'results': {
          'alt': {'value': 25, 'unit': 'U/L', 'isNormal': true},
          'ast': {'value': 30, 'unit': 'U/L', 'isNormal': true},
          'albumin': {'value': 4.2, 'unit': 'g/dL', 'isNormal': true},
        }
      },
      {
        'code': 'THYROID',
        'name': 'Thyroid Function Test',
        'category': 'endocrinology',
        'results': {
          'tsh': {'value': 2.5, 'unit': 'mIU/L', 'isNormal': true},
          't3': {'value': 120, 'unit': 'ng/dL', 'isNormal': true},
          't4': {'value': 8.5, 'unit': 'µg/dL', 'isNormal': true},
        }
      },
    ];

    final statuses = ['completed', 'completed', 'completed', 'completed', 'completed', 'processing', 'processing', 'requested', 'scheduled'];

    for (int i = 0; i < 40; i++) {
      final patientId = patientIds[i % patientIds.length];
      final doctorId = doctorIds[i % doctorIds.length];
      final doctorName = doctorDetails[i % doctorDetails.length]['fullName'];
      final testData = testTypes[i % testTypes.length];
      final status = statuses[i % statuses.length];

      // Get patient name
      final patientDoc = await _firestore.collection('users').doc(patientId).get();
      final patientName = patientDoc.data()?['fullName'] ?? 'Patient ${i + 1}';

      final orderedDate = now.subtract(Duration(days: 15 - (i % 15)));
      final scheduledDate = orderedDate.add(const Duration(days: 1));
      final completedDate = status == 'completed' 
          ? scheduledDate.add(Duration(hours: 20 + (i % 4)))
          : null;

      await _firestore.collection('patientLabResults').add({
        'resultNumber': 'LAB-2024-${2000 + i}',
        'patientId': patientId,
        'patientName': patientName,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'labTestId': 'test_${testData['code']}_$i',
        'testCode': testData['code'],
        'testName': testData['name'],
        'testCategory': testData['category'],
        'orderedDate': Timestamp.fromDate(orderedDate),
        'scheduledDate': Timestamp.fromDate(scheduledDate),
        'scheduledTime': '${8 + (i % 8)}:00 AM',
        'completedDate': completedDate != null ? Timestamp.fromDate(completedDate) : null,
        'status': status,
        'results': status == 'completed' ? testData['results'] as Map<String, dynamic> : {},
        'aiExplanation': status == 'completed' 
          ? _getAIExplanation(testData['code'] as String)
          : '',
        'aiGeneratedAt': status == 'completed' ? Timestamp.fromDate(completedDate ?? now) : null,
        'interpretationSummary': status == 'completed'
          ? _getInterpretationSummary(testData['code'] as String)
          : '',
        'recommendations': status == 'completed' ? _getRecommendations(i) : [],
        'flaggedAbnormalities': [],
        'reportUrl': status == 'completed' ? 'https://example.com/reports/LAB-2024-${2000 + i}.pdf' : '',
        'attachments': [],
        'notes': status == 'completed' 
          ? 'Lab test completed and reviewed. Results are within expected ranges.'
          : (status == 'processing' ? 'Test is being processed in the laboratory' : 'Awaiting lab scheduling'),
        'verifiedBy': status == 'completed' ? doctorId : null,
        'verifiedAt': completedDate != null ? Timestamp.fromDate(completedDate) : null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // Helper methods for diagnoses
  String _getRandomDiagnosis(int index) {
    final diagnoses = [
      'Hypertension - Stage 1',
      'Type 2 Diabetes Mellitus',
      'Acute Bronchitis',
      'Migraine Headache',
      'Gastroesophageal Reflux Disease (GERD)',
      'Allergic Rhinitis',
      'Hyperlipidemia',
      'Hypothyroidism',
      'Asthma - Mild Intermittent',
      'Sinusitis',
    ];
    return diagnoses[index % diagnoses.length];
  }

  String _getTestName(String code) {
    final testNames = {
      'CBC': 'Complete Blood Count',
      'GLUCOSE': 'Fasting Glucose',
      'LIPID': 'Lipid Profile',
      'KIDNEY': 'Kidney Function Test',
      'LIVER': 'Liver Function Test',
      'THYROID': 'Thyroid Function Test',
    };
    return testNames[code] ?? code;
  }

  String _getAIExplanation(String code) {
    final explanations = {
      'CBC': 'Complete blood count shows healthy cell counts. Hemoglobin, WBC, and platelet levels are all within normal ranges indicating good overall blood health.',
      'LIPID': 'Lipid profile shows excellent cholesterol levels with healthy HDL/LDL ratio. Triglycerides are well-controlled.',
      'KIDNEY': 'Kidney function markers are all normal, indicating healthy renal filtration and waste elimination.',
      'LIVER': 'Liver enzymes are within normal limits, showing good hepatic function and metabolism.',
      'THYROID': 'Thyroid function tests are normal with appropriate hormone levels, indicating balanced thyroid metabolism.',
    };
    return explanations[code] ?? 'Test results are within normal range.';
  }

  String _getInterpretationSummary(String code) {
    final summaries = {
      'CBC': 'All blood cell counts normal - No anemia or infection detected',
      'LIPID': 'Excellent lipid profile - Low cardiovascular risk',
      'KIDNEY': 'Normal kidney function - No renal dysfunction detected',
      'LIVER': 'Normal liver function - No hepatic disease detected',
      'THYROID': 'Thyroid function normal - Hormones in optimal range',
    };
    return summaries[code] ?? 'Normal results - No abnormalities detected';
  }

  List<String> _getRecommendations(int index) {
    final recommendations = [
      ['Continue regular exercise', 'Maintain balanced diet', 'Follow-up in 6 months'],
      ['Increase physical activity', 'Reduce sodium intake', 'Schedule follow-up in 3 months'],
      ['Monitor blood sugar levels', 'Consult with dietitian', 'Annual checkup recommended'],
      ['Take prescribed medications regularly', 'Reduce stress', 'Follow-up in 2 months'],
      ['Continue current treatment plan', 'Maintain healthy lifestyle', 'Routine follow-up'],
      ['Retest in one month', 'Lifestyle modifications recommended', 'Consult specialist if abnormal'],
    ];
    return recommendations[index % recommendations.length];
  }


  List<String> _getRandomSymptoms(int index) {
    final symptoms = [
      ['Chest pain', 'Shortness of breath', 'Dizziness'],
      ['Fatigue', 'Increased thirst', 'Frequent urination'],
      ['Persistent cough', 'Fever', 'Sore throat'],
      ['Severe headache', 'Light sensitivity', 'Nausea'],
      ['Heartburn', 'Abdominal discomfort', 'Difficulty swallowing'],
      ['Nasal congestion', 'Sneezing', 'Itchy eyes'],
      ['Elevated cholesterol levels'],
      ['Fatigue', 'Weight gain', 'Cold sensitivity'],
      ['Shortness of breath', 'Wheezing', 'Chest tightness'],
      ['Facial pain', 'Nasal drainage', 'Headache'],
    ];
    return symptoms[index % symptoms.length];
  }

  String _getRandomTreatment(int index) {
    final treatments = [
      'Amlodipine 5mg daily, regular exercise, low-sodium diet',
      'Metformin 500mg twice daily, diabetes education, dietary counseling',
      'Amoxicillin 500mg thrice daily for 7 days, rest',
      'Sumatriptan 50mg as needed, stress management, preventive therapy with Propranolol',
      'Omeprazole 20mg daily, dietary modifications, avoid triggers',
      'Cetirizine 10mg daily, saline nasal spray, avoid allergens',
      'Atorvastatin 10mg daily, exercise, dietary changes',
      'Levothyroxine 50mcg daily, monitor TSH levels',
      'Albuterol inhaler as needed, Fluticasone inhaler daily',
      'Nasal decongestants, saline irrigation, antibiotics if needed',
    ];
    return treatments[index % treatments.length];
  }

  // Helper methods for generating realistic names
  String _getArabicName(int index) {
    final names = ['Ahmed', 'Fatima', 'Mohammed', 'Aisha', 'Omar'];
    return names[index % names.length];
  }

  String _getDoctorName(int index) {
    final names = ['Ahmed Al-Rashid', 'Fatima Khan', 'Omar Hassan', 'Layla Ali', 'Khalid Mansoor'];
    return names[index % names.length];
  }

  String _getSpecialization(int index) {
    final specs = ['Cardiologist', 'Neurologist', 'Orthopedist', 'Dermatologist', 'General Practitioner'];
    return specs[index % specs.length];
  }

  String _getDepartment(int index) {
    final depts = ['Cardiology', 'Neurology', 'Orthopedics', 'Dermatology', 'General Medicine'];
    return depts[index % depts.length];
  }

  /// Step 6: Create lab technicians
  Future<void> _createLabTechnicians() async {
    final labTechnicianData = [
      {
        'name': 'Sarah Al-Otaibi',
        'license': 'LAB-TECH-10001',
        'specialization': ['Hematology', 'Blood Banking'],
        'completedTests': 450,
      },
      {
        'name': 'Hassan Al-Nasser',
        'license': 'LAB-TECH-10002',
        'specialization': ['Clinical Chemistry', 'Biochemistry'],
        'completedTests': 380,
      },
      {
        'name': 'Noor Al-Shuwairi',
        'license': 'LAB-TECH-10003',
        'specialization': ['Hematology', 'Urinalysis'],
        'completedTests': 420,
      },
      {
        'name': 'Amira Al-Ghufaili',
        'license': 'LAB-TECH-10004',
        'specialization': ['Microbiology', 'Bacteriology'],
        'completedTests': 200,
      },
      {
        'name': 'Tariq Al-Mutairi',
        'license': 'LAB-TECH-10005',
        'specialization': ['Clinical Chemistry', 'Toxicology'],
        'completedTests': 350,
      },
    ];

    for (int i = 0; i < labTechnicianData.length; i++) {
      try {
        final data = labTechnicianData[i];
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: 'labtech$i@halis.com',
          password: 'password123',
        );

        final uid = userCredential.user!.uid;

        // Create user document
        await _firestore.collection('users').doc(uid).set({
          'uid': uid,
          'email': 'labtech$i@halis.com',
          'fullName': data['name'],
          'phoneNumber': '+96650${4000000 + i}',
          'role': 'lab_technician',
          'licenseNumber': data['license'],
          'certifications': ['Clinical Laboratory Science', 'Phlebotomy', 'CLIA Certified'],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Create lab technician profile
        await _firestore.collection('labTechnicians').add({
          'uid': uid,
          'fullName': data['name'],
          'email': 'labtech$i@halis.com',
          'phoneNumber': '+96650${4000000 + i}',
          'licenseNumber': data['license'],
          'certifications': ['Clinical Laboratory Science', 'Phlebotomy', 'CLIA Certified'],
          'specializations': data['specialization'],
          'isActive': true,
          'workingHours': {
            'sunday': {'start': '08:00', 'end': '16:00'},
            'monday': {'start': '08:00', 'end': '16:00'},
            'tuesday': {'start': '08:00', 'end': '16:00'},
            'wednesday': {'start': '08:00', 'end': '16:00'},
            'thursday': {'start': '08:00', 'end': '16:00'},
            'friday': {'start': '09:00', 'end': '13:00'},
          },
          'testsCompleted': data['completedTests'],
          'accuracy': 98.5,
          'department': 'Laboratory',
          'joinDate': Timestamp.fromDate(DateTime(2023, 1, 15)),
          'performanceRating': 4.5,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        if (e.toString().contains('email-already-in-use')) {
          print('Lab technician labtech$i@halis.com already exists, skipping...');
        }
      }
    }
  }

  /// Step 7: Create admin accounts
  Future<void> _createAdmins() async {
    final adminData = [
      {
        'name': 'Admin Ali Al-Harbi',
        'level': 'super_admin',
        'department': 'Executive',
      },
      {
        'name': 'Admin Noura Al-Shammari',
        'level': 'admin',
        'department': 'Operations',
      },
      {
        'name': 'Admin Saeed Al-Kahtani',
        'level': 'admin',
        'department': 'Finance',
      },
    ];

    for (int i = 0; i < adminData.length; i++) {
      try {
        final data = adminData[i];
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: 'admin$i@halis.com',
          password: 'password123',
        );

        final uid = userCredential.user!.uid;

        // Create user document
        await _firestore.collection('users').doc(uid).set({
          'uid': uid,
          'email': 'admin$i@halis.com',
          'fullName': data['name'],
          'phoneNumber': '+96650${5000000 + i}',
          'role': 'admin',
          'adminLevel': data['level'],
          'department': data['department'],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Create admin profile with detailed permissions
        final adminPermissions = data['level'] == 'super_admin' 
          ? [
              // User Management
              'view_users',
              'manage_users',
              'view_appointments',
              'manage_appointments',
              'view_employees',
              'manage_employees',
              'view_lab_results',
              'manage_lab_results',
              'view_diagnoses',
              'manage_diagnoses',
              'view_reports',
              'generate_reports',
              'manage_system',
              'view_audit_logs',
              'manage_settings',
              'manage_roles',
              'export_data',
            ]
          : [
              'view_users',
              'view_appointments',
              'manage_appointments',
              'view_lab_results',
              'manage_lab_results',
              'view_diagnoses',
              'view_reports',
              'generate_reports',
              'view_audit_logs',
            ];

        await _firestore.collection('admins').add({
          'uid': uid,
          'fullName': data['name'],
          'email': 'admin$i@halis.com',
          'phoneNumber': '+96650${5000000 + i}',
          'adminLevel': data['level'],
          'department': data['department'],
          'permissions': adminPermissions,
          'isActive': true,
          'lastLoginAt': FieldValue.serverTimestamp(),
          'loginCount': 42 + (i * 15),
          'actionsPerformed': 150 + (i * 50),
          'joinDate': Timestamp.fromDate(DateTime(2023, 6, 1)),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        if (e.toString().contains('email-already-in-use')) {
          print('Admin admin$i@halis.com already exists, skipping...');
        }
      }
    }
  }
}