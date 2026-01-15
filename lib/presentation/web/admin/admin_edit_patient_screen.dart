// ============================================================================
// ADMIN EDIT PATIENT SCREEN
// lib/presentation/web/admin/admin_edit_patient_screen.dart
// ============================================================================
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_colors.dart';
import '../widgets/web_sidebar.dart';
import '../widgets/web_app_bar.dart';

class AdminEditPatientScreen extends StatefulWidget {
  final String patientId;
  const AdminEditPatientScreen({super.key, required this.patientId});

  @override
  State<AdminEditPatientScreen> createState() => _AdminEditPatientScreenState();
}

class _AdminEditPatientScreenState extends State<AdminEditPatientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _emergencyRelationController = TextEditingController();
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadPatientData();
  }

  Future<void> _loadPatientData() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(widget.patientId).get();
      if (doc.exists) {
        final data = doc.data()!;
        _nameController.text = data['fullName'] ?? '';
        _phoneController.text = data['phoneNumber'] ?? '';
        _addressController.text = data['address'] ?? '';
        final emergency = data['emergencyContact'] as Map?;
        _emergencyNameController.text = emergency?['name'] ?? '';
        _emergencyPhoneController.text = emergency?['phone'] ?? '';
        _emergencyRelationController.text = emergency?['relationship'] ?? '';
      }
    } catch (e) {
      print('Error loading patient: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _savePatient() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(widget.patientId).update({
        'fullName': _nameController.text.trim(),
        'phoneNumber': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'emergencyContact': {
          'name': _emergencyNameController.text.trim(),
          'phone': _emergencyPhoneController.text.trim(),
          'relationship': _emergencyRelationController.text.trim(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Patient updated!'), backgroundColor: Colors.green));
        context.go('/web/admin/patients');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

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
                const WebAppBar(title: 'Edit Patient', isOnDashboard: false),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : Center(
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
                                        const Text('Edit Patient Information', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 24),
                                        TextFormField(controller: _nameController, decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()), validator: (v) => v?.isEmpty ?? true ? 'Required' : null),
                                        const SizedBox(height: 16),
                                        TextFormField(controller: _phoneController, decoration: const InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder()), validator: (v) => v?.isEmpty ?? true ? 'Required' : null),
                                        const SizedBox(height: 16),
                                        TextFormField(controller: _addressController, decoration: const InputDecoration(labelText: 'Address', border: OutlineInputBorder()), maxLines: 2),
                                        const SizedBox(height: 24),
                                        const Text('Emergency Contact', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 16),
                                        TextFormField(controller: _emergencyNameController, decoration: const InputDecoration(labelText: 'Emergency Contact Name', border: OutlineInputBorder())),
                                        const SizedBox(height: 16),
                                        TextFormField(controller: _emergencyPhoneController, decoration: const InputDecoration(labelText: 'Emergency Contact Phone', border: OutlineInputBorder())),
                                        const SizedBox(height: 16),
                                        TextFormField(controller: _emergencyRelationController, decoration: const InputDecoration(labelText: 'Relationship', border: OutlineInputBorder())),
                                        const SizedBox(height: 24),
                                        Row(
                                          children: [
                                            Expanded(child: OutlinedButton(onPressed: () => context.go('/web/admin/patients'), child: const Text('Cancel'))),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: _isSaving ? null : _savePatient,
                                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                                                child: _isSaving ? const CircularProgressIndicator() : const Text('Save Changes'),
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