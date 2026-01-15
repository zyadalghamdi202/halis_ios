// lib/presentation/web/widgets/web_sidebar.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_colors.dart';

class WebSidebar extends StatelessWidget {
  final String userRole; // 'doctor', 'lab_technician', 'admin'
  final String userName;
  final String currentRoute;

  const WebSidebar({
    super.key,
    required this.userRole,
    required this.userName,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      color: AppColors.primary,
      child: Column(
        children: [
          _buildLogo(),
          const Divider(color: Colors.white24, height: 1),
          _buildUserInfo(),
          const Divider(color: Colors.white24, height: 1),
          Expanded(child: _buildNavigationItems(context)),
          const Divider(color: Colors.white24, height: 1),
          _buildLogoutButton(context),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.medical_services, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 12),
          const Text(
            'HALIS',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.white,
            child: Icon(Icons.person, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userName.isNotEmpty ? userName : 'Loading...',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _getRoleDisplayName(),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getRoleDisplayName() {
    switch (userRole) {
      case 'doctor':
        return 'Doctor';
      case 'lab_technician':
        return 'Lab Technician';
      case 'admin':
        return 'Administrator';
      default:
        return 'User';
    }
  }

  Widget _buildNavigationItems(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: _getMenuItems(context),
    );
  }

  List<Widget> _getMenuItems(BuildContext context) {
    switch (userRole) {
      case 'doctor':
        return [
          _buildNavItem(context, icon: Icons.dashboard, label: 'Dashboard', route: '/web/dashboard'),
          _buildNavItem(context, icon: Icons.calendar_today, label: 'My Schedule', route: '/web/appointments'),
          _buildNavItem(context, icon: Icons.people, label: 'Patients', route: '/web/patients'),
        ];
      case 'lab_technician':
        return [
          _buildNavItem(context, icon: Icons.dashboard, label: 'Dashboard', route: '/web/lab-tech/dashboard'),
          _buildNavItem(context, icon: Icons.science, label: 'Lab Tests', route: '/web/lab-tech/tests'),
        ];
      case 'admin':
        return [
          _buildNavItem(context, icon: Icons.dashboard, label: 'Dashboard', route: '/web/admin/dashboard'),
          _buildNavItem(context, icon: Icons.badge, label: 'Employees', route: '/web/admin/employees'),
          _buildNavItem(context, icon: Icons.local_hospital, label: 'Patients', route: '/web/admin/patients'),
          _buildNavItem(context, icon: Icons.person_add, label: 'Create User', route: '/web/admin/create-user'),
          const Divider(color: Colors.white24),
          _buildNavItem(context, icon: Icons.cloud_upload, label: 'Seed Database', route: '/web/admin/seed'),
        ];
      default:
        return [];
    }
  }

  Widget _buildNavItem(BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
  }) {
    final isSelected = currentRoute == route;
    return ListTile(
      selected: isSelected,
      selectedTileColor: Colors.white12,
      leading: Icon(icon, color: Colors.white),
      title: Text(label, style: const TextStyle(color: Colors.white)),
      onTap: () => context.go(route),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.logout, color: Colors.white),
      title: const Text('Logout', style: TextStyle(color: Colors.white)),
      onTap: () async {
        await FirebaseAuth.instance.signOut();
        if (context.mounted) {
          context.go('/web/auth');
        }
      },
    );
  }
}