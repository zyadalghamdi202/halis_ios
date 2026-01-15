// lib/presentation/web/patients/web_patients_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';

class WebPatientsScreen extends StatefulWidget {
  const WebPatientsScreen({super.key});

  @override
  State<WebPatientsScreen> createState() => _WebPatientsScreenState();
}

class _WebPatientsScreenState extends State<WebPatientsScreen> {
  final _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _doctorId = '';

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
            .collection('users')
            .where('uid', isEqualTo: user.uid)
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _updatePatientData(String patientId, Map<String, dynamic> data) {
    final nameController = TextEditingController(text: data['fullName'] ?? '');
    final ageController = TextEditingController(text: data['age']?.toString() ?? '');
    final genderController = TextEditingController(text: data['gender'] ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Patient Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ageController,
              decoration: const InputDecoration(labelText: 'Age', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: genderController,
              decoration: const InputDecoration(labelText: 'Gender', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _firestore.collection('users').doc(patientId).update({
                'fullName': nameController.text,
                'age': int.tryParse(ageController.text) ?? 0,
                'gender': genderController.text,
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Patient data updated successfully')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Patients'),
        backgroundColor: AppColors.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/web/dashboard'),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search Patients',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _doctorId.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : StreamBuilder<QuerySnapshot>(
                      stream: _firestore
                          .collection('appointments')
                          .where('doctorId', isEqualTo: _doctorId)
                          .snapshots(),
                      builder: (context, appointmentSnapshot) {
                        if (appointmentSnapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (appointmentSnapshot.hasError) {
                          return Center(child: Text('Error: ${appointmentSnapshot.error}'));
                        }

                        // Get unique patient IDs from appointments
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

                        // Fetch patient data for each unique patient ID
                        return FutureBuilder<List<DocumentSnapshot>>(
                          future: Future.wait(
                            patientIds.map((patientId) =>
                                _firestore.collection('users').doc(patientId).get()),
                          ),
                          builder: (context, patientSnapshot) {
                            if (patientSnapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (patientSnapshot.hasError) {
                              return Center(child: Text('Error: ${patientSnapshot.error}'));
                            }

                            final patients = patientSnapshot.data ?? [];
                            final filteredPatients = patients
                                .where((patient) {
                                  final data = patient.data() as Map<String, dynamic>?;
                                  final fullName = data?['fullName'] ?? '';
                                  return fullName.toLowerCase().contains(_searchController.text.toLowerCase());
                                })
                                .toList();

                            if (filteredPatients.isEmpty) {
                              return const Center(child: Text('No matching patients found'));
                            }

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
            ),
          ],
        ),
      ),
    );
  }
}
