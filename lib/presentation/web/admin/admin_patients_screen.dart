// ============================================================================
// ADMIN PATIENTS SCREEN
// lib/presentation/web/admin/admin_patients_screen.dart
// ============================================================================
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_colors.dart';
import '../widgets/web_sidebar.dart';
import '../widgets/web_app_bar.dart';

class AdminPatientsScreen extends StatefulWidget {
  const AdminPatientsScreen({super.key});

  @override
  State<AdminPatientsScreen> createState() => _AdminPatientsScreenState();
}

class _AdminPatientsScreenState extends State<AdminPatientsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          WebSidebar(userRole: 'admin', userName: '', currentRoute: '/web/admin/patients'),
          Expanded(
            child: Column(
              children: [
                const WebAppBar(title: 'Patient Management', isOnDashboard: false),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Patients', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 24),
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search patients...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                        ),
                        const SizedBox(height: 24),
                        Expanded(
                          child: StreamBuilder<QuerySnapshot>(
                            stream: _firestore.collection('users').where('role', isEqualTo: 'patient').snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              var patients = snapshot.data?.docs ?? [];
                              if (_searchQuery.isNotEmpty) {
                                patients = patients.where((doc) {
                                  final name = (doc.data() as Map)['fullName']?.toString().toLowerCase() ?? '';
                                  final mrn = (doc.data() as Map)['medicalRecordNumber']?.toString().toLowerCase() ?? '';
                                  return name.contains(_searchQuery) || mrn.contains(_searchQuery);
                                }).toList();
                              }
                              return Card(
                                child: ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: patients.length,
                                  separatorBuilder: (_, __) => const Divider(),
                                  itemBuilder: (context, index) {
                                    final data = patients[index].data() as Map<String, dynamic>;
                                    return ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: Colors.blue.shade100,
                                        child: Icon(Icons.person, color: Colors.blue),
                                      ),
                                      title: Text(data['fullName'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600)),
                                      subtitle: Text('MRN: ${data['medicalRecordNumber']}\n${data['email']}\nPhone: ${data['phoneNumber'] ?? 'No phone'}'),
                                      trailing: ElevatedButton(
                                        onPressed: () => context.go('/web/admin/edit-patient/${patients[index].id}'),
                                        child: const Text('Edit'),
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}