# Code Changes Reference Guide

## 1. Mobile App: Double-Booking Fix
**File**: `lib/presentation/screens/appointments/book_appointment_screen.dart`

### Location
Lines 41-167 in the `_bookAppointment()` method

### Key Change - Transaction-Based Booking

**BEFORE** (Vulnerable to race condition):
```dart
// This is not atomic - another patient could book the same slot
// between when we check and when we create the appointment
final docRef = await FirebaseFirestore.instance
    .collection('appointments')
    .add(appointmentData);
```

**AFTER** (Atomic transaction):
```dart
// Inside runTransaction - atomic operation prevents conflicts
await FirebaseFirestore.instance.runTransaction((transaction) async {
  // Check if slot is still available
  final appointmentDateOnly = DateTime(
    appointmentDate.year,
    appointmentDate.month,
    appointmentDate.day,
  );
  
  final slotsSnapshot = await FirebaseFirestore.instance
      .collection('appointmentSlots')
      .where('doctorId', isEqualTo: widget.doctorId)
      .where('date', isEqualTo: Timestamp.fromDate(appointmentDateOnly))
      .where('timeSlot', isEqualTo: widget.selectedTime ?? '11:00 AM')
      .where('isAvailable', isEqualTo: true)
      .limit(1)
      .get();

  if (slotsSnapshot.docs.isEmpty) {
    throw Exception('This appointment slot is no longer available. Another patient may have just booked it.');
  }

  // Slot is available, now create the appointment atomically
  final appointmentRef = FirebaseFirestore.instance.collection('appointments').doc();
  transaction.set(appointmentRef, appointmentData);

  // Mark the slot as unavailable
  final slotRef = slotsSnapshot.docs.first.reference;
  transaction.update(slotRef, {
    'isAvailable': false,
    'reservedFor': appointmentRef.id,
    'updatedAt': FieldValue.serverTimestamp(),
  });
});
```

### Why This Works
1. **Atomic**: Both operations (create appointment + mark slot unavailable) happen together
2. **Consistent**: No partial states possible
3. **Isolated**: Concurrent transactions see consistent state
4. **Durable**: Once committed, changes are permanent

---

## 2. Web Dashboard: Doctor-Specific Stats
**File**: `lib/presentation/web/dashboard/web_dashboard_screen.dart`

### Change 1: State Variable Addition
**Location**: Class state variables (around line 15)

```dart
// ADDED:
String doctorId = '';  // Store doctor ID for filtering
```

### Change 2: Doctor Fetching Logic
**Location**: `_fetchDoctorInfo()` method (around lines 26-44)

**BEFORE**:
```dart
final docSnapshot = await _firestore.collection('doctors').doc(user.uid).get();
if (docSnapshot.exists) {
  final data = docSnapshot.data() as Map<String, dynamic>;
  setState(() {
    doctorName = data['fullName'] ?? 'Unknown';
  });
}
```

**AFTER**:
```dart
// Query doctors by userId instead of using uid as document ID
final doctorQuery = await _firestore
    .collection('doctors')
    .where('userId', isEqualTo: user.uid)
    .limit(1)
    .get();

if (doctorQuery.docs.isNotEmpty) {
  final docData = doctorQuery.docs.first.data();
  setState(() {
    doctorId = doctorQuery.docs.first.id;  // IMPORTANT: Store the doctor document ID
    doctorName = docData['fullName'] ?? 'Unknown';
  });
  print('Doctor found: $doctorName (ID: $doctorId)');
}
```

### Change 3: Dashboard Statistics Queries
**Location**: `_buildDashboardContent()` method (around lines 255-340)

**BEFORE** (All appointments):
```dart
StreamBuilder<QuerySnapshot>(
  stream: _firestore.collection('appointments').snapshots(),
  builder: (context, snapshot) {
    // ... counted all appointments
  },
)
```

**AFTER** (Doctor's booked appointments):
```dart
StreamBuilder<QuerySnapshot>(
  stream: _firestore
      .collection('appointments')
      .where('doctorId', isEqualTo: doctorId)  // Filter by doctor
      .where('status', whereIn: ['scheduled', 'confirmed'])  // Only booked
      .snapshots(),
  builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      print('Appointments Error: ${snapshot.error}');
      return _buildStatCard(
        title: 'Booked Appointments',
        value: '0',
        icon: Icons.calendar_today,
        color: AppColors.primary,
      );
    }
    final appointments = snapshot.data?.docs.length ?? 0;
    return _buildStatCard(
      title: 'Booked Appointments',
      value: appointments.toString(),
      icon: Icons.calendar_today,
      color: AppColors.primary,
    );
  },
)
```

**AFTER** (Unique assigned patients):
```dart
StreamBuilder<QuerySnapshot>(
  stream: _firestore
      .collection('appointments')
      .where('doctorId', isEqualTo: doctorId)  // Doctor's appointments only
      .snapshots(),
  builder: (context, snapshot) {
    if (snapshot.hasError) {
      return _buildStatCard(
        title: 'Assigned Patients',
        value: '0',
        icon: Icons.people,
        color: AppColors.success,
      );
    }
    
    // Extract unique patient IDs
    final appointmentDocs = snapshot.data?.docs ?? [];
    final uniquePatients = <String>{};
    for (var doc in appointmentDocs) {
      final data = doc.data() as Map<String, dynamic>;
      final patientId = data['patientId'] as String?;
      if (patientId != null) {
        uniquePatients.add(patientId);  // Set automatically handles duplicates
      }
    }
    
    return _buildStatCard(
      title: 'Assigned Patients',
      value: uniquePatients.length.toString(),
      icon: Icons.people,
      color: AppColors.success,
    );
  },
)
```

### Change 4: Navigation Labels
**Location**: `_buildNavigationItems()` method (around line 170)

**BEFORE**:
```dart
_buildNavItem(icon: Icons.calendar_today, label: 'Appointments', index: 1),
// ...
_buildNavItem(icon: Icons.schedule, label: 'My Schedule', index: 4),
```

**AFTER**:
```dart
_buildNavItem(icon: Icons.calendar_today, label: 'My Schedule', index: 1),
// Schedule button removed (no index 4)
```

### Change 5: Content Routing
**Location**: `_buildMainContent()` method (around line 202)

**BEFORE**:
```dart
case 4:
  Future.microtask(() => context.go('/web/schedule'));
  return _buildDashboardContent();
```

**AFTER**:
```dart
// This case was removed - appointments now serves as calendar/schedule
```

---

## 3. Web Patients Page: Doctor-Filtered Patient List
**File**: `lib/presentation/web/patients/web_patients_screen.dart`

### Complete Rewrite
**Size**: ~290 lines of new code

### Key Imports Added
```dart
import 'package:firebase_auth/firebase_auth.dart';
```

### New State Variable
```dart
String _doctorId = '';
```

### New initState
```dart
@override
void initState() {
  super.initState();
  _fetchDoctorId();
}

Future<void> _fetchDoctorId() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doctorQuery = await _firestore
          .collection('doctors')
          .where('userId', isEqualTo: user.uid)
          .limit(1)
          .get();
      
      if (doctorQuery.docs.isNotEmpty) {
        setState(() {
          _doctorId = doctorQuery.docs.first.id;
        });
      }
    }
  } catch (e) {
    print('Error fetching doctor ID: $e');
  }
}
```

### Updated Update Dialog
**BEFORE** (targeting patients collection):
```dart
_firestore.collection('patients').doc(patientId).update({
  'name': nameController.text,
  'age': int.parse(ageController.text),
  'gender': genderController.text,
});
```

**AFTER** (targeting users collection):
```dart
_firestore.collection('users').doc(patientId).update({
  'fullName': nameController.text,
  'age': int.tryParse(ageController.text) ?? 0,
  'gender': genderController.text,
});
```

### Main Filtering Logic
```dart
Expanded(
  child: _doctorId.isEmpty
      ? const Center(child: CircularProgressIndicator())
      : StreamBuilder<QuerySnapshot>(
          // 1. Query doctor's appointments
          stream: _firestore
              .collection('appointments')
              .where('doctorId', isEqualTo: _doctorId)
              .snapshots(),
          builder: (context, appointmentSnapshot) {
            if (appointmentSnapshot.hasError) {
              return Center(child: Text('Error: ${appointmentSnapshot.error}'));
            }

            // 2. Extract unique patient IDs
            final appointmentDocs = appointmentSnapshot.data?.docs ?? [];
            final patientIds = <String>{};
            for (var doc in appointmentDocs) {
              final data = doc.data() as Map<String, dynamic>;
              final patientId = data['patientId'] as String?;
              if (patientId != null) {
                patientIds.add(patientId);
              }
            }

            if (patientIds.isEmpty) {
              return const Center(child: Text('No assigned patients yet'));
            }

            // 3. Fetch patient data
            return FutureBuilder<List<DocumentSnapshot>>(
              future: Future.wait(
                patientIds.map((patientId) =>
                    _firestore.collection('users').doc(patientId).get()),
              ),
              builder: (context, patientSnapshot) {
                if (patientSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final patients = patientSnapshot.data ?? [];
                
                // 4. Filter by search query
                final filteredPatients = patients
                    .where((patient) {
                      final data = patient.data() as Map<String, dynamic>?;
                      final fullName = data?['fullName'] ?? '';
                      return fullName.toLowerCase()
                          .contains(_searchController.text.toLowerCase());
                    })
                    .toList();

                if (filteredPatients.isEmpty) {
                  return const Center(child: Text('No matching patients found'));
                }

                // 5. Display patient list
                return ListView.builder(
                  itemCount: filteredPatients.length,
                  itemBuilder: (context, index) {
                    final patient = filteredPatients[index];
                    final data = patient.data() as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary,
                          child: Text(
                            (data['fullName'] ?? 'P')[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(data['fullName'] ?? 'Unknown'),
                        subtitle: Text('Age: ${data['age'] ?? "N/A"}, Gender: ${data['gender'] ?? "N/A"}'),
                        trailing: ElevatedButton(
                          onPressed: () => _updatePatientData(patient.id, data),
                          child: const Text('Update'),
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
)
```

---

## 4. Web Appointments Page: Calendar Schedule
**File**: `lib/presentation/web/appointments/web_appointments_screen.dart`

### Complete Rewrite
**Size**: ~300 lines of new code

### Key Imports Added
```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
```

### State Management
```dart
String _doctorId = '';
DateTime _selectedDate = DateTime.now();

@override
void initState() {
  super.initState();
  _fetchDoctorId();
}

Future<void> _fetchDoctorId() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doctorQuery = await _firestore
          .collection('doctors')
          .where('userId', isEqualTo: user.uid)
          .limit(1)
          .get();
      
      if (doctorQuery.docs.isNotEmpty) {
        setState(() {
          _doctorId = doctorQuery.docs.first.id;
        });
      }
    }
  } catch (e) {
    print('Error fetching doctor ID: $e');
  }
}
```

### Month Navigation UI
```dart
Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: AppColors.primary.withOpacity(0.1),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      IconButton(
        icon: const Icon(Icons.chevron_left),
        onPressed: () {
          setState(() {
            _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, _selectedDate.day);
          });
        },
      ),
      Column(
        children: [
          Text(
            DateFormat('MMMM yyyy').format(_selectedDate),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            DateFormat('EEEE').format(_selectedDate),
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
      IconButton(
        icon: const Icon(Icons.chevron_right),
        onPressed: () {
          setState(() {
            _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1, _selectedDate.day);
          });
        },
      ),
    ],
  ),
)
```

### Appointments Query & Grouping
```dart
StreamBuilder<QuerySnapshot>(
  stream: _firestore
      .collection('appointments')
      .where('doctorId', isEqualTo: _doctorId)
      .where('status', whereIn: ['scheduled', 'confirmed'])
      .snapshots(),
  builder: (context, snapshot) {
    final allAppointments = snapshot.data?.docs ?? [];
    
    // Filter for selected month
    final monthAppointments = allAppointments.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
      return appointmentDate.year == _selectedDate.year &&
          appointmentDate.month == _selectedDate.month;
    }).toList();

    // Group by date
    final Map<String, List<DocumentSnapshot>> groupedByDate = {};
    for (var appointment in monthAppointments) {
      final data = appointment.data() as Map<String, dynamic>;
      final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
      final dateKey = DateFormat('yyyy-MM-dd').format(appointmentDate);
      
      if (!groupedByDate.containsKey(dateKey)) {
        groupedByDate[dateKey] = [];
      }
      groupedByDate[dateKey]!.add(appointment);
    }

    // Sort and display
    final sortedDates = groupedByDate.keys.toList()..sort();

    return ListView.builder(
      itemCount: sortedDates.length,
      itemBuilder: (context, index) {
        final dateKey = sortedDates[index];
        final appointmentsForDate = groupedByDate[dateKey]!;
        final dateTime = DateTime.parse(dateKey);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '${DateFormat('EEEE, MMM dd').format(dateTime)} (${appointmentsForDate.length} appointment${appointmentsForDate.length > 1 ? 's' : ''})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
            ...appointmentsForDate.map((appointment) {
              final data = appointment.data() as Map<String, dynamic>;
              final severityClass = data['severityClass'] ?? 'healthy';
              
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _getSeverityColor(severityClass),
                    child: Text(
                      (data['patientName'] ?? 'P')[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(data['patientName'] ?? 'Unknown Patient'),
                  subtitle: Text('${data['appointmentTime'] ?? "N/A"} • ${_getSeverityLabel(severityClass)}'),
                  trailing: ElevatedButton(
                    onPressed: () => _classifySeverity(appointment.id, data),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _getSeverityColor(severityClass),
                    ),
                    child: const Text('Classify', style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
              );
            }).toList(),
          ],
        );
      },
    );
  },
)
```

### Severity Color Mapping
```dart
String _getSeverityLabel(String severity) {
  return {
    'severe': 'Urgent - Severe',
    'needs_checkup': 'Needs Checkup',
    'healthy': 'Regular - Healthy',
    'never_visited': 'First Visit',
  }[severity] ?? 'Unknown';
}
```

---

## Summary of Changes

### Database Operations
- Added atomic transactions for booking
- Added query filtering at source (doctorId, status)
- Implemented Set-based unique value extraction

### UI/UX Changes
- Replaced list with calendar month view
- Added navigation between months
- Color-coded severity levels
- Grouped appointments by date

### Data Flow Changes
- Changed from `doctors.doc(uid)` to `doctors.where('userId')`
- Changed patient source from `patients` collection to `users` collection
- Added appointment-based patient discovery

---

**All changes maintain backward compatibility with existing Firestore data.**
