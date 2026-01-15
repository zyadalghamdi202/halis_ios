// ============================================================================
// ADMIN CREATE USER SCREEN
// lib/presentation/web/admin/admin_create_user_screen.dart
// ============================================================================
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_colors.dart';
import '../widgets/web_sidebar.dart';
import '../widgets/web_app_bar.dart';

class AdminCreateUserScreen extends StatefulWidget {
  const AdminCreateUserScreen({super.key});

  @override
  State<AdminCreateUserScreen> createState() => _AdminCreateUserScreenState();
}

class _AdminCreateUserScreenState extends State<AdminCreateUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _selectedRole = 'doctor';
  String _selectedSpecialization = 'Cardiologist';
  String _selectedDepartment = 'Cardiology';
  bool _isCreating = false;

  final _specializations = ['Cardiologist', 'Neurologist', 'Orthopedist', 'Dermatologist', 'General Practitioner'];
  final _departments = ['Cardiology', 'Neurology', 'Orthopedics', 'Dermatology', 'General Medicine'];

  Future<void> _createUser() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isCreating = true);
    
    try {
      // Get current admin user and their credentials
      final currentAdmin = FirebaseAuth.instance.currentUser;
      if (currentAdmin == null) {
        throw Exception('Admin not logged in');
      }
      
      // Store admin email (we'll need it to re-authenticate)
      final adminEmail = currentAdmin.email!;
      
      // Create new user with email/password
      final userCred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      
      final userData = {
        'uid': userCred.user!.uid,
        'email': _emailController.text.trim(),
        'fullName': _nameController.text.trim(),
        'phoneNumber': _phoneController.text.trim(),
        'role': _selectedRole,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (_selectedRole == 'doctor') {
        userData['specialization'] = _selectedSpecialization;
        userData['department'] = _selectedDepartment;
        userData['licenseNumber'] = 'LIC-${DateTime.now().millisecondsSinceEpoch}';
      }
      await FirebaseFirestore.instance.collection('users').doc(userCred.user!.uid).set(userData);
      
      // Also save to role-specific collections
      if (_selectedRole == 'doctor') {
        await FirebaseFirestore.instance.collection('users').add({
          'uid': userCred.user!.uid,
          'fullName': _nameController.text.trim(),
          'specialization': _selectedSpecialization,
          'department': _selectedDepartment,
          'email': _emailController.text.trim(),
          'phoneNumber': _phoneController.text.trim(),
          'licenseNumber': userData['licenseNumber'],
          'yearsOfExperience': 0,
          'bio': '',
          'profileImageUrl': '',
          'isAvailable': true,
          'rating': 0.0,
          'totalAppointments': 0,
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
      } else if (_selectedRole == 'lab_technician') {
        await FirebaseFirestore.instance.collection('labTechnicians').add({
          'uid': userCred.user!.uid,
          'fullName': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'phoneNumber': _phoneController.text.trim(),
          'licenseNumber': 'LAB-${DateTime.now().millisecondsSinceEpoch}',
          'department': _selectedDepartment,
          'isAvailable': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      
      context.go('/web/admin/dashboard');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('User created successfully!'),
        backgroundColor: Colors.green,
      ));
      
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          WebSidebar(userRole: 'admin', userName: '', currentRoute: '/web/admin/create-user'),
          Expanded(
            child: Column(
              children: [
                const WebAppBar(title: 'Create New User', isOnDashboard: false),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Create New Employee', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 24),
                                  DropdownButtonFormField<String>(
                                    value: _selectedRole,
                                    decoration: const InputDecoration(labelText: 'Role', border: OutlineInputBorder()),
                                    items: const [
                                      DropdownMenuItem(value: 'doctor', child: Text('Doctor')),
                                      DropdownMenuItem(value: 'lab_technician', child: Text('Lab Technician')),
                                    ],
                                    onChanged: (value) => setState(() => _selectedRole = value!),
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _nameController,
                                    decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()),
                                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _emailController,
                                    decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                                    validator: (v) => v?.contains('@') != true ? 'Invalid email' : null,
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _phoneController,
                                    decoration: const InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder()),
                                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _passwordController,
                                    obscureText: true,
                                    decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
                                    validator: (v) => (v?.length ?? 0) < 6 ? 'Min 6 characters' : null,
                                  ),
                                  if (_selectedRole == 'doctor') ...[
                                    const SizedBox(height: 16),
                                    DropdownButtonFormField<String>(
                                      value: _selectedSpecialization,
                                      decoration: const InputDecoration(labelText: 'Specialization', border: OutlineInputBorder()),
                                      items: _specializations.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                                      onChanged: (value) => setState(() => _selectedSpecialization = value!),
                                    ),
                                    const SizedBox(height: 16),
                                    DropdownButtonFormField<String>(
                                      value: _selectedDepartment,
                                      decoration: const InputDecoration(labelText: 'Department', border: OutlineInputBorder()),
                                      items: _departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                                      onChanged: (value) => setState(() => _selectedDepartment = value!),
                                    ),
                                  ],
                                  const SizedBox(height: 24),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => context.go('/web/admin/employees'),
                                          child: const Text('Cancel'),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: _isCreating ? null : _createUser,
                                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                                          child: _isCreating ? const CircularProgressIndicator() : const Text('Create User'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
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