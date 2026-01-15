// ============================================================================
// lib/presentation/screens/profile/profile_screen.dart
// User profile screen showing personal information
// ============================================================================
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../widgets/app_drawer.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _userData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      
      if (mounted) {
        setState(() {
          _userData = doc.data();
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _userData == null
              ? const Center(child: Text('No user data found'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Profile Picture
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            (_userData!['fullName'] as String)[0].toUpperCase(),
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Name
                      Text(
                        _userData!['fullName'] ?? 'User',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Role Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          (_userData!['role'] as String).toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Information Cards
                      _buildInfoCard(
                        'Personal Information',
                        [
                          _buildInfoRow('Email', _userData!['email'] ?? 'N/A'),
                          _buildInfoRow('Phone', _userData!['phoneNumber'] ?? 'N/A'),
                          if (_userData!['gender'] != null)
                            _buildInfoRow('Gender', _userData!['gender']),
                          if (_userData!['dateOfBirth'] != null)
                            _buildInfoRow(
                              'Date of Birth',
                              DateFormat('MMM d, yyyy').format(
                                (_userData!['dateOfBirth'] as Timestamp).toDate(),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      if (_userData!['role'] == 'patient') ...[
                        _buildInfoCard(
                          'Medical Information',
                          [
                            _buildInfoRow(
                              'Medical Record Number',
                              _userData!['medicalRecordNumber'] ?? 'N/A',
                            ),
                            if (_userData!['address'] != null && 
                                (_userData!['address'] as String).isNotEmpty)
                              _buildInfoRow('Address', _userData!['address']),
                          ],
                        ),

                        const SizedBox(height: 16),

                        if (_userData!['emergencyContact'] != null)
                          _buildInfoCard(
                            'Emergency Contact',
                            [
                              _buildInfoRow(
                                'Name',
                                _userData!['emergencyContact']['name'] ?? 'N/A',
                              ),
                              _buildInfoRow(
                                'Phone',
                                _userData!['emergencyContact']['phone'] ?? 'N/A',
                              ),
                              _buildInfoRow(
                                'Relationship',
                                _userData!['emergencyContact']['relationship'] ?? 'N/A',
                              ),
                            ],
                          ),
                      ],

                      const SizedBox(height: 32),

                      // // Edit Profile Button (placeholder)
                      // SizedBox(
                      //   width: double.infinity,
                      //   height: 54,
                      //   child: OutlinedButton(
                      //     onPressed: () {
                      //       ScaffoldMessenger.of(context).showSnackBar(
                      //         const SnackBar(
                      //           content: Text('Edit profile feature coming soon'),
                      //         ),
                      //       );
                      //     },
                      //     style: OutlinedButton.styleFrom(
                      //       side: BorderSide(color: AppColors.primary),
                      //       shape: RoundedRectangleBorder(
                      //         borderRadius: BorderRadius.circular(12),
                      //       ),
                      //     ),
                      //     child: Text(
                      //       'Edit Profile',
                      //       style: TextStyle(
                      //         fontSize: 16,
                      //         fontWeight: FontWeight.w600,
                      //         color: AppColors.primary,
                      //       ),
                      //     ),
                      //   ),
                      // ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
