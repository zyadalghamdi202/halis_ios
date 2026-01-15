// ============================================================================
// lib/presentation/widgets/app_drawer.dart
// This is your sidebar menu that slides from the left
// ============================================================================
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';

/// The sidebar drawer that appears when you tap the menu icon
/// This provides navigation to all major screens in the app
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  /// Gets the current user's profile data to display in the drawer header
  Future<Map<String, dynamic>?> _getUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    
    return doc.data();
  }

  Future<void> _handleSignOut(BuildContext context) async {
    print('🔵 SIGN OUT: Starting sign out process...');
    
    // Show confirmation dialog first
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    print('🔵 SIGN OUT: Dialog result = $confirmed');

    if (confirmed == true) {
      try {
        print('🔵 SIGN OUT: Calling Firebase signOut()...');
        
        await FirebaseAuth.instance.signOut();
        
        print('✅ SIGN OUT: Successfully signed out from Firebase');
        
        if (context.mounted) {
          print('🔵 SIGN OUT: Navigating to /login...');
          context.go('/login');
          print('🔵 SIGN OUT: Navigation called');
        }
        
      } catch (e) {
        print('🔴 SIGN OUT ERROR: $e');
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error signing out: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // /// Signs out the user and navigates back to login screen
  // Future<void> _handleSignOut(BuildContext context) async {
  //   // Show confirmation dialog first
  //   final confirmed = await showDialog<bool>(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       title: const Text('Sign Out'),
  //       content: const Text('Are you sure you want to sign out?'),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(context, false),
  //           child: const Text('Cancel'),
  //         ),
  //         TextButton(
  //           onPressed: () => Navigator.pop(context, true),
  //           child: const Text('Sign Out'),
  //         ),
  //       ],
  //     ),
  //   );

  //   if (confirmed == true && context.mounted) {
  //     try {
  //       await FirebaseAuth.instance.signOut();
  //       if (context.mounted) {
  //         context.go('/login');
  //       }
  //     } catch (e) {
  //       if (context.mounted) {
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           SnackBar(
  //             content: Text('Error signing out: $e'),
  //             backgroundColor: AppColors.error,
  //           ),
  //         );
  //       }
  //     }
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: FutureBuilder<Map<String, dynamic>?>(
        future: _getUserData(),
        builder: (context, snapshot) {
          final userData = snapshot.data;
          final userName = userData?['fullName'] ?? 'User';
          final userEmail = userData?['email'] ?? '';

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              // Drawer Header - Shows user profile picture and name
              UserAccountsDrawerHeader(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text(
                    userName[0].toUpperCase(),
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                accountName: Text(
                  userName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                accountEmail: Text(userEmail),
              ),

              // Home
              ListTile(
                leading: Icon(Icons.home, color: AppColors.primary),
                title: const Text('Home'),
                onTap: () {
                  Navigator.pop(context); // Close drawer
                  context.go('/home');
                },
              ),

              // My Appointments
              ListTile(
                leading: Icon(Icons.calendar_today, color: AppColors.primary),
                title: const Text('My Appointments'),
                subtitle: const Text('View all appointments'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/appointments');
                },
              ),

              // Lab Tests
              ListTile(
                leading: Icon(Icons.science, color: AppColors.primary),
                title: const Text('Lab Tests'),
                subtitle: const Text('View test results'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/lab-tests');
                },
              ),

              const Divider(),

              // Profile
              ListTile(
                leading: Icon(Icons.person, color: AppColors.primary),
                title: const Text('My Profile'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/profile');
                },
              ),

              // // Settings (placeholder for future)
              // ListTile(
              //   leading: Icon(Icons.settings, color: AppColors.textSecondary),
              //   title: const Text('Settings'),
              //   onTap: () {
              //     Navigator.pop(context);
              //     ScaffoldMessenger.of(context).showSnackBar(
              //       const SnackBar(content: Text('Settings coming soon')),
              //     );
              //   },
              // ),

              // const Divider(),

              // // Sign Out
              // ListTile(
              //   leading: Icon(Icons.logout, color: AppColors.error),
              //   title: const Text('Sign Out'),
              //   onTap: () {
              //     Navigator.pop(context); // Close drawer first
              //     _handleSignOut(context);
              //   },
              // ),

              // Version info at bottom
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'HALIS v1.0.0',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}