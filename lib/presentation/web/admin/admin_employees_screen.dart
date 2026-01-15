// ============================================================================
// ADMIN EMPLOYEES SCREEN
// lib/presentation/web/admin/admin_employees_screen.dart
// ============================================================================
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_colors.dart';
import '../widgets/web_sidebar.dart';
import '../widgets/web_app_bar.dart';

class AdminEmployeesScreen extends StatefulWidget {
  const AdminEmployeesScreen({super.key});

  @override
  State<AdminEmployeesScreen> createState() => _AdminEmployeesScreenState();
}

class _AdminEmployeesScreenState extends State<AdminEmployeesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _selectedRole = 'all'; // all, doctor, lab_technician
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          WebSidebar(
            userRole: 'admin',
            userName: '',
            currentRoute: '/web/admin/employees',
          ),
          Expanded(
            child: Column(
              children: [
                WebAppBar(
                  title: 'Employee Management',
                  isOnDashboard: false,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Employees',
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => context.go('/web/admin/create-user'),
                              icon: const Icon(Icons.add),
                              label: const Text('Add Employee'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        // Search and Filter
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: 'Search employees...',
                                  prefixIcon: const Icon(Icons.search),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                              ),
                            ),
                            const SizedBox(width: 16),
                            ChoiceChip(label: const Text('All'), selected: _selectedRole == 'all', onSelected: (_) => setState(() => _selectedRole = 'all')),
                            const SizedBox(width: 8),
                            ChoiceChip(label: const Text('Doctors'), selected: _selectedRole == 'doctor', onSelected: (_) => setState(() => _selectedRole = 'doctor')),
                            const SizedBox(width: 8),
                            ChoiceChip(label: const Text('Lab Techs'), selected: _selectedRole == 'lab_technician', onSelected: (_) => setState(() => _selectedRole = 'lab_technician')),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Expanded(
                          child: StreamBuilder<QuerySnapshot>(
                            stream: _selectedRole == 'all'
                                ? _firestore.collection('users').where('role', whereIn: ['doctor', 'lab_technician']).snapshots()
                                : _firestore.collection('users').where('role', isEqualTo: _selectedRole).snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              var employees = snapshot.data?.docs ?? [];
                              if (_searchQuery.isNotEmpty) {
                                employees = employees.where((doc) {
                                  final name = (doc.data() as Map)['fullName']?.toString().toLowerCase() ?? '';
                                  final email = (doc.data() as Map)['email']?.toString().toLowerCase() ?? '';
                                  return name.contains(_searchQuery) || email.contains(_searchQuery);
                                }).toList();
                              }
                              return Card(
                                child: ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: employees.length,
                                  separatorBuilder: (_, __) => const Divider(),
                                  itemBuilder: (context, index) {
                                    final data = employees[index].data() as Map<String, dynamic>;
                                    final role = data['role'] as String;
                                    return ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: role == 'doctor' ? Colors.green.shade100 : Colors.orange.shade100,
                                        child: Icon(
                                          role == 'doctor' ? Icons.medical_services : Icons.science,
                                          color: role == 'doctor' ? Colors.green : Colors.orange,
                                        ),
                                      ),
                                      title: Text(data['fullName'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600)),
                                      subtitle: Text('${data['email']}\n${data['phoneNumber'] ?? 'No phone'}'),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: role == 'doctor' ? Colors.green.shade100 : Colors.orange.shade100,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              role == 'doctor' ? 'DOCTOR' : 'LAB TECH',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: role == 'doctor' ? Colors.green.shade700 : Colors.orange.shade700,
                                              ),
                                            ),
                                          ),
                                        ],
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



