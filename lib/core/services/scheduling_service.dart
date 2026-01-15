// lib/core/services/scheduling_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Smart Slot Generation Service for HALIS
/// Generates classified appointment slots based on:
/// - Severity classification (which patients can book each slot)
/// - Time intervals (morning, afternoon, evening)
/// - Date proximity (earlier dates for severe cases)
/// 
/// Patients will see slots that match their severity and preferences
class SchedulingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Configuration
  static const int SLOT_DURATION_MINUTES = 30;
  
  // Slot distribution by severity (percentage of slots per severity)
  static const Map<String, double> SEVERITY_DISTRIBUTION = {
    'severe': 0.30,           // 30% of slots for severe cases
    'needs_checkup': 0.25,    // 25% for needs checkup
    'healthy': 0.20,          // 20% for healthy
    'never_visited': 0.15,    // 15% for new patients
    'any': 0.10,              // 10% open to all
  };
  
  // Date proximity windows by severity (days from now)
  static const Map<String, int> SEVERITY_DATE_WINDOWS = {
    'severe': 7,           // Severe cases: next 7 days
    'needs_checkup': 14,   // Needs checkup: next 14 days
    'healthy': 30,         // Healthy: next 30 days
    'never_visited': 21,   // New patients: next 21 days
    'any': 30,             // Any: full period
  };

  /// Generate appointment slots for all doctors
  /// Slots are classified by severity (not assigned to specific patients)
  Future<Map<String, dynamic>> generateSlots({
    required String periodType,
    required DateTime startDate,
  }) async {
    try {
      print('📅 Starting slot generation for $periodType starting ${startDate.toIso8601String()}');
      
      // Step 1: Get all active doctors
      final doctors = await _getActiveDoctors();
      print('👨‍⚕️ Found ${doctors.length} active doctors');
      
      if (doctors.isEmpty) {
        print('⚠️ No active doctors found');
        return <String, dynamic>{
          'slots': <Map<String, dynamic>>[],
          'summary': <String, dynamic>{
            'totalDoctors': 0,
            'totalSlots': 0,
            'doctorBreakdown': <String, int>{},
            'startDate': startDate.toIso8601String(),
            'endDate': startDate.add(const Duration(days: 7)).toIso8601String(),
          }
        };
      }
      
      // Step 2: Calculate end date
      final endDate = periodType == 'week' 
          ? startDate.add(const Duration(days: 7))
          : startDate.add(const Duration(days: 30));
      
      // Step 3: Generate slots for each doctor
      final allSlots = <Map<String, dynamic>>[];
      final doctorSlotCounts = <String, int>{};
      
      for (var doctor in doctors) {
        try {
          final uid = (doctor['uid'] as String?)?.trim() ?? '';
          final doctorName = (doctor['fullName'] as String?)?.trim() ?? 'Unknown';
          final doctorSpec = (doctor['specialization'] as String?)?.trim() ?? 'General';

          if (uid.isEmpty) {
            print('⚠️ Skipping doctor with empty uid: $doctorName');
            continue;
          }

          print('🔄 Processing slots for $doctorName...');
          
          final slots = await _generateDoctorSlots(
            uid: uid,
            doctorName: doctorName,
            doctorSpec: doctorSpec,
            startDate: startDate,
            endDate: endDate,
          );
          
          allSlots.addAll(slots);
          doctorSlotCounts[doctorName] = slots.length;
          
          print('✅ Generated ${slots.length} slots for $doctorName');
        } catch (e) {
          print('⚠️ Error processing doctor: $e');
          continue;
        }
      }
      
      print('🎉 Slot generation completed! Total slots: ${allSlots.length}');
      
      return <String, dynamic>{
        'slots': allSlots,
        'summary': <String, dynamic>{
          'totalDoctors': doctors.length,
          'totalSlots': allSlots.length,
          'doctorBreakdown': doctorSlotCounts,
          'startDate': startDate.toIso8601String(),
          'endDate': endDate.toIso8601String(),
        }
      };
      
    } catch (e) {
      print('❌ Error generating slots: $e');
      return <String, dynamic>{
        'slots': <Map<String, dynamic>>[],
        'summary': <String, dynamic>{
          'totalDoctors': 0,
          'totalSlots': 0,
          'doctorBreakdown': <String, int>{},
          'error': e.toString(),
        }
      };
    }
  }

  /// Generate slots for a specific doctor
  Future<List<Map<String, dynamic>>> _generateDoctorSlots({
    required String uid,
    required String doctorName,
    required String doctorSpec,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      print('🔄 Generating slots for doctor: $doctorName (uid: $uid)');
      
      // Step 1: Get doctor's working hours
      final workingHours = await _getDoctorWorkingHours(uid);
      
      // Step 2: Generate all possible time slots
      final timeSlots = _generateTimeSlots(
        startDate: startDate,
        endDate: endDate,
        workingHours: workingHours,
      );
      
      print('  🕐 Generated ${timeSlots.length} time slots for $doctorName');
      
      // Step 3: Classify slots by severity
      final classifiedSlots = _classifySlotsBySeverity(
        timeSlots: timeSlots,
        uid: uid,
        doctorName: doctorName,
        doctorSpec: doctorSpec,
        startDate: startDate,
      );
      
      print('  ✓ Classified ${classifiedSlots.length} slots by severity for $doctorName');
      
      // Verify data in first slot
      if (classifiedSlots.isNotEmpty) {
        final firstSlot = classifiedSlots.first;
        print('  ✓ First slot doctor: ${firstSlot['doctorName']}, uid: ${firstSlot['uid']}');
      }
      
      return classifiedSlots;
    } catch (e) {
      print('❌ Error generating slots for $doctorName: $e');
      return [];
    }
  }

  /// Generate all possible time slots for the period
  List<Map<String, dynamic>> _generateTimeSlots({
    required DateTime startDate,
    required DateTime endDate,
    required Map<String, Map<String, String>> workingHours,
  }) {
    List<Map<String, dynamic>> slots = [];
    DateTime currentDate = startDate;
    
    while (currentDate.isBefore(endDate)) {
      // Skip weekends (Friday & Saturday in Saudi Arabia)
      if (currentDate.weekday == DateTime.friday || 
          currentDate.weekday == DateTime.saturday) {
        currentDate = currentDate.add(const Duration(days: 1));
        continue;
      }
      
      // Get day name
      final dayName = _getDayName(currentDate.weekday);
      
      // Check if doctor works this day
      if (workingHours.containsKey(dayName)) {
        final hours = workingHours[dayName]!;
        final startTime = _parseTime(hours['start']!);
        final endTime = _parseTime(hours['end']!);
        
        // Generate slots for this day
        DateTime slotTime = DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day,
          startTime['hour']!,
          startTime['minute']!,
        );
        
        final dayEndTime = DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day,
          endTime['hour']!,
          endTime['minute']!,
        );
        
        while (slotTime.isBefore(dayEndTime)) {
          // Skip lunch break (13:00-14:00)
          if (slotTime.hour != 13) {
            final timeInterval = _getTimeInterval(slotTime.hour);
            
            slots.add({
              'date': DateTime(currentDate.year, currentDate.month, currentDate.day),
              'time': _formatTime(slotTime),
              'timeInterval': timeInterval,
            });
          }
          
          slotTime = slotTime.add(Duration(minutes: SLOT_DURATION_MINUTES));
        }
      }
      
      currentDate = currentDate.add(const Duration(days: 1));
    }
    
    return slots;
  }

  /// Classify slots by severity level
  /// This determines which patients can book each slot
  List<Map<String, dynamic>> _classifySlotsBySeverity({
    required List<Map<String, dynamic>> timeSlots,
    required String uid,
    required String doctorName,
    required String doctorSpec,
    required DateTime startDate,
  }) {
    List<Map<String, dynamic>> classifiedSlots = [];
    
    // Validate inputs
    if (uid.isEmpty || doctorName.isEmpty) {
      print('⚠️ Invalid doctor data: uid=$uid, doctorName=$doctorName');
    }
    
    final totalSlots = timeSlots.length;
    Map<String, int> slotsPerSeverity = {};
    
    SEVERITY_DISTRIBUTION.forEach((severity, percentage) {
      slotsPerSeverity[severity] = (totalSlots * percentage).round();
    });
    
    print('  📊 Slot distribution for $doctorName: $slotsPerSeverity');
    
    final sortedSlots = List<Map<String, dynamic>>.from(timeSlots)
      ..sort((a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));
    
    int index = 0;
    
    for (var severity in ['severe', 'needs_checkup', 'never_visited', 'healthy', 'any']) {
      final slotsNeeded = slotsPerSeverity[severity] ?? 0;
      int assigned = 0;
      
      if (severity == 'severe') {
        for (int i = index; i < sortedSlots.length && assigned < slotsNeeded; i++) {
          final slot = sortedSlots[i];
          
          final newSlot = {
            'uid': uid,
            'doctorId': uid,
            'doctorName': doctorName,
            'doctorSpecialization': doctorSpec,
            'date': Timestamp.fromDate(slot['date'] as DateTime),
            'timeSlot': slot['time'],
            'timeInterval': slot['timeInterval'],
            'severityClass': severity,
            'isAvailable': true,
            'isReserved': false,
            'reservedFor': null,
            'reservedUntil': null,
            'priorityScore': _getSeverityPriority(severity),
            'maxDaysFromNow': SEVERITY_DATE_WINDOWS[severity],
          };
          
          classifiedSlots.add(newSlot);
          assigned++;
          index++;
        }
      } else {
        final step = (sortedSlots.length - index) ~/ (slotsNeeded + 1);
        
        for (int i = 0; i < slotsNeeded && index < sortedSlots.length; i++) {
          final slot = sortedSlots[index];
          
          final newSlot = {
            'uid': uid,
            'doctorId': uid,
            'doctorName': doctorName,
            'doctorSpecialization': doctorSpec,
            'date': Timestamp.fromDate(slot['date'] as DateTime),
            'timeSlot': slot['time'],
            'timeInterval': slot['timeInterval'],
            'severityClass': severity,
            'isAvailable': true,
            'isReserved': false,
            'reservedFor': null,
            'reservedUntil': null,
            'priorityScore': _getSeverityPriority(severity),
            'maxDaysFromNow': SEVERITY_DATE_WINDOWS[severity],
          };
          
          classifiedSlots.add(newSlot);
          assigned++;
          index += step > 0 ? step : 1;
        }
      }
      
      print('  ✓ Assigned $assigned slots for $severity ($doctorName)');
    }
    
    return classifiedSlots;
  }

  /// Get priority score for severity
  int _getSeverityPriority(String severity) {
    const priorities = {
      'severe': 100,
      'needs_checkup': 60,
      'never_visited': 80,
      'healthy': 30,
      'any': 50,
    };
    return priorities[severity] ?? 50;
  }

  /// Get available slots for a patient based on their severity and preferences
  Future<List<Map<String, dynamic>>> getAvailableSlotsForPatient({
    required String patientId,
    required String patientSeverity,
    required String preferredTimeInterval,
    String? uid,
    String? specialization,
    int limit = 20,
  }) async {
    try {
      print('🔍 Finding slots for patient $patientId (severity: $patientSeverity)');
      
      // Build query
      Query query = _firestore.collection('appointmentSlots')
          .where('isAvailable', isEqualTo: true)
          .where('isReserved', isEqualTo: false);
      
      // Filter by doctor if specified
      if (uid != null) {
        query = query.where('uid', isEqualTo: uid);
      }
      
      // Filter by specialization if specified
      if (specialization != null) {
        query = query.where('doctorSpecialization', isEqualTo: specialization);
      }
      
      // Get slots
      final snapshot = await query.get();
      
      // Filter and sort in memory
      List<Map<String, dynamic>> eligibleSlots = [];
      
      for (var doc in snapshot.docs) {
        final slotData = doc.data() as Map<String, dynamic>;
        final slotSeverity = slotData['severityClass'] as String;
        final slotDate = (slotData['date'] as Timestamp).toDate();
        final now = DateTime.now();
        
        // Check if patient can book this slot
        if (_canPatientBookSlot(patientSeverity, slotSeverity)) {
          // Check date window
          final daysFromNow = slotDate.difference(now).inDays;
          final maxDays = SEVERITY_DATE_WINDOWS[patientSeverity] ?? 30;
          
          if (daysFromNow <= maxDays) {
            // Calculate match score
            int matchScore = 0;
            
            // Severity match bonus
            if (slotSeverity == patientSeverity) {
              matchScore += 50;
            } else if (slotSeverity == 'any') {
              matchScore += 30;
            }
            
            // Time preference match bonus
            if (slotData['timeInterval'] == preferredTimeInterval) {
              matchScore += 40;
            }
            
            // Earlier date bonus for severe cases
            if (patientSeverity == 'severe') {
              matchScore += (30 - daysFromNow).clamp(0, 30).toInt();
            }
            
            eligibleSlots.add({
              ...slotData,
              'id': doc.id,
              'matchScore': matchScore,
            });
          }
        }
      }
      
      // Sort by match score (highest first)
      eligibleSlots.sort((a, b) => 
        (b['matchScore'] as int).compareTo(a['matchScore'] as int)
      );
      
      // Take top matches
      final result = eligibleSlots.take(limit).toList();
      
      print('✅ Found ${result.length} eligible slots for patient');
      
      return result;
      
    } catch (e) {
      print('❌ Error finding slots: $e');
      rethrow;
    }
  }

  /// Check if a patient with given severity can book a slot with given severity class
  bool _canPatientBookSlot(String patientSeverity, String slotSeverity) {
    // "any" slots can be booked by anyone
    if (slotSeverity == 'any') return true;
    
    // Exact match
    if (patientSeverity == slotSeverity) return true;
    
    // Severe patients can book any slot (highest priority)
    if (patientSeverity == 'severe') return true;
    
    // Never visited patients can book healthy slots
    if (patientSeverity == 'never_visited' && slotSeverity == 'healthy') {
      return true;
    }
    
    // Needs checkup can book healthy slots
    if (patientSeverity == 'needs_checkup' && slotSeverity == 'healthy') {
      return true;
    }
    
    return false;
  }

  /// Reserve a slot temporarily for a patient (15 minutes)
  Future<bool> reserveSlot({
    required String slotId,
    required String patientId,
  }) async {
    try {
      final slotRef = _firestore.collection('appointmentSlots').doc(slotId);
      final slotDoc = await slotRef.get();
      
      if (!slotDoc.exists) return false;
      
      final slotData = slotDoc.data()!;
      
      // Check if already reserved
      if (slotData['isReserved'] == true) {
        final reservedUntil = (slotData['reservedUntil'] as Timestamp?)?.toDate();
        if (reservedUntil != null && reservedUntil.isAfter(DateTime.now())) {
          print('⚠️ Slot already reserved');
          return false;
        }
      }
      
      // Check if still available
      if (slotData['isAvailable'] != true) {
        print('⚠️ Slot no longer available');
        return false;
      }
      
      // Reserve the slot
      await slotRef.update({
        'isReserved': true,
        'reservedFor': patientId,
        'reservedUntil': Timestamp.fromDate(
          DateTime.now().add(const Duration(minutes: 15))
        ),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      print('✅ Slot reserved for patient $patientId');
      return true;
      
    } catch (e) {
      print('❌ Error reserving slot: $e');
      return false;
    }
  }

  /// Book a slot (convert reservation to appointment)
  Future<String?> bookSlot({
    required String slotId,
    required String patientId,
    required String patientName,
    String? reason,
    List<String>? symptoms,
  }) async {
    try {
      final slotRef = _firestore.collection('appointmentSlots').doc(slotId);
      final slotDoc = await slotRef.get();
      
      if (!slotDoc.exists) return null;
      
      final slotData = slotDoc.data()!;
      
      // Verify reservation
      if (slotData['reservedFor'] != patientId) {
        print('⚠️ Slot not reserved for this patient');
        return null;
      }
      
      // Create appointment
      final appointmentRef = await _firestore.collection('appointments').add({
        'appointmentNumber': 'APT-${DateTime.now().millisecondsSinceEpoch}',
        'patientId': patientId,
        'patientName': patientName,
        'doctorId': slotData['doctorId'],
        'doctorName': slotData['doctorName'],
        'doctorSpecialization': slotData['doctorSpecialization'],
        'appointmentDate': slotData['date'],
        'appointmentTime': slotData['timeSlot'],
        'timeSlot': slotData['timeInterval'],
        'duration': SLOT_DURATION_MINUTES,
        'severityClass': slotData['severityClass'],
        'severity': slotData['severityClass'],
        'status': 'scheduled',
        'confirmationStatus': 'confirmed',
        'reason': reason ?? 'Checkup',
        'symptoms': symptoms ?? [],
        'isSuggested': false,
        'isPatientSelected': true,
        'scheduledBy': 'patient',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': patientId,
      });
      
      // Mark slot as unavailable
      await slotRef.update({
        'isAvailable': false,
        'isReserved': false,
        'bookedBy': patientId,
        'bookedAt': FieldValue.serverTimestamp(),
        'appointmentId': appointmentRef.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      print('✅ Appointment booked successfully: ${appointmentRef.id}');
      return appointmentRef.id;
      
    } catch (e) {
      print('❌ Error booking slot: $e');
      return null;
    }
  }

  /// Save generated slots to Firebase
  Future<void> saveSlotsToFirebase({
    required List<Map<String, dynamic>> slots,
  }) async {
    final batch = _firestore.batch();
    int slotCount = 0;
    
    try {
      print('💾 Saving ${slots.length} slots to Firebase...');
      
      for (var slot in slots) {
        final docRef = _firestore.collection('appointmentSlots').doc();
        
        batch.set(docRef, {
          ...slot,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        
        slotCount++;
        
        // Commit batch every 500 operations
        if (slotCount % 500 == 0) {
          await batch.commit();
          print('  ✅ Committed batch of 500 slots...');
        }
      }
      
      // Commit remaining
      if (slotCount % 500 != 0) {
        await batch.commit();
      }
      
      print('🎉 Successfully saved $slotCount slots to Firebase!');
      
    } catch (e) {
      print('❌ Error saving slots: $e');
      rethrow;
    }
  }

  /// Clear existing slots in date range
  Future<void> clearExistingSlots({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      print('🗑️ Clearing existing slots...');
      
      final snapshot = await _firestore
          .collection('appointmentSlots')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThan: Timestamp.fromDate(endDate))
          .get();
      
      final batch = _firestore.batch();
      int deleteCount = 0;
      
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
        deleteCount++;
        
        if (deleteCount % 500 == 0) {
          await batch.commit();
        }
      }
      
      if (deleteCount % 500 != 0) {
        await batch.commit();
      }
      
      print('✅ Deleted $deleteCount existing slots');
      
    } catch (e) {
      print('❌ Error clearing slots: $e');
      rethrow;
    }
  }

  // Helper methods
  Future<List<Map<String, dynamic>>> _getActiveDoctors() async {
    try {
      // First try to get doctors with isActive: true
      var snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'doctor')
          .where('isActive', isEqualTo: true)
          .get();
      
      // If no active doctors found, get all doctors (isActive might not be set)
      if (snapshot.docs.isEmpty) {
        print('⚠️ No doctors with isActive:true found, fetching all doctors...');
        snapshot = await _firestore
            .collection('users')
            .where('role', isEqualTo: 'doctor')
            .get();
      }

      if (snapshot.docs.isEmpty) {
        print('⚠️ No doctors found in database');
        return [];
      }

      print('✅ Found ${snapshot.docs.length} doctors');

      // Use default values for missing/null fields
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          ...data,
          'uid': doc.id,
          'fullName': data['fullName']?.toString() ?? 'Unknown',
          'specialization': data['specialization']?.toString() ?? 'General',
          'isActive': data['isActive'] ?? true,
        };
      }).toList();
    } catch (e) {
      print('❌ Error fetching active doctors: $e');
      return [];
    }
  }

  Future<Map<String, Map<String, String>>> _getDoctorWorkingHours(
    String uid,
  ) async {
    final doctorDoc = await _firestore
        .collection('users')
        .where('uid', isEqualTo: uid)
        .where('role', isEqualTo: 'doctor')
        .limit(1)
        .get();
    
    if (doctorDoc.docs.isEmpty) {
      return {
        'sunday': {'start': '09:00', 'end': '17:00'},
        'monday': {'start': '09:00', 'end': '17:00'},
        'tuesday': {'start': '09:00', 'end': '17:00'},
        'wednesday': {'start': '09:00', 'end': '17:00'},
        'thursday': {'start': '09:00', 'end': '17:00'},
      };
    }
    
    final data = doctorDoc.docs.first.data();
    final workingHours = data['workingHours'] as Map<String, dynamic>?;
    
    if (workingHours == null) {
      return {
        'sunday': {'start': '09:00', 'end': '17:00'},
        'monday': {'start': '09:00', 'end': '17:00'},
        'tuesday': {'start': '09:00', 'end': '17:00'},
        'wednesday': {'start': '09:00', 'end': '17:00'},
        'thursday': {'start': '09:00', 'end': '17:00'},
      };
    }
    
    return Map<String, Map<String, String>>.from(workingHours);
  }

  String _getDayName(int weekday) {
    const days = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
    return days[weekday - 1];
  }

  Map<String, int> _parseTime(String time) {
    final parts = time.split(':');
    return {
      'hour': int.parse(parts[0]),
      'minute': int.parse(parts[1]),
    };
  }

  String _formatTime(DateTime time) {
    final hour = time.hour > 12 ? time.hour - 12 : (time.hour == 0 ? 12 : time.hour);
    final period = time.hour >= 12 ? 'PM' : 'AM';
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  String _getTimeInterval(int hour) {
    if (hour >= 9 && hour < 12) return 'morning';
    if (hour >= 13 && hour < 17) return 'afternoon';
    return 'evening';
  }

  /// Calculate patient severity based on appointment history with a specific doctor
  Future<String> _calculatePatientSeverity(
    String patientId,
    String uid,
  ) async {
    try {
      final appointments = await _firestore
          .collection('appointments')
          .where('patientId', isEqualTo: patientId)
          .where('doctorId', isEqualTo: uid)
          .orderBy('appointmentDate', descending: true)
          .limit(5)
          .get();

      if (appointments.docs.isEmpty) {
        return 'never_visited';
      }

      // Check if there's a recent diagnosis with high severity
      for (var appt in appointments.docs) {
        final apptData = appt.data();
        if (apptData.containsKey('severity')) {
          final severity = apptData['severity'] as String?;
          if (severity == 'severe') {
            return 'severe';
          }
        }
      }

      // Check appointment frequency
      if (appointments.docs.length >= 3) {
        return 'needs_checkup';
      }

      return 'healthy';
    } catch (e) {
      print('❌ Error calculating patient severity: $e');
      return 'healthy';
    }
  }
}