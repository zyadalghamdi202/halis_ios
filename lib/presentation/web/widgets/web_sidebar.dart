import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';

class WebSidebar extends StatelessWidget {
  final String userRole;
  final String userName;
  final String currentRoute;

  const WebSidebar({
    Key? key,
    required this.userRole,
    required this.userName,
    required this.currentRoute,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      color: AppColors.primary,
      child: Column(
        children: [
          // Logo/Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HALIS',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  userRole.replaceAll('_', ' ').toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24),
          // Navigation Items
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: _buildMenuItems(context),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMenuItems(BuildContext context) {
    List<MenuItem> menuItems = [];

    if (userRole == 'doctor') {
      menuItems = [
        MenuItem(
          icon: Icons.dashboard,
          label: 'Dashboard',
          route: '/web/dashboard',
        ),
        MenuItem(
          icon: Icons.calendar_today,
          label: 'Schedule',
          route: '/web/schedule',
        ),
        MenuItem(
          icon: Icons.calendar_month,
          label: 'Appointments',
          route: '/web/appointments',
        ),
        MenuItem(
          icon: Icons.science,
          label: 'Lab Results',
          route: '/web/lab_results',
        ),
        MenuItem(
          icon: Icons.people,
          label: 'Patients',
          route: '/web/patients',
        ),
      ];
    } else if (userRole == 'lab_technician') {
      menuItems = [
        MenuItem(
          icon: Icons.dashboard,
          label: 'Dashboard',
          route: '/web/lab-tech/dashboard',
        ),
        MenuItem(
          icon: Icons.assignment,
          label: 'Lab Tests',
          route: '/web/lab-tech/tests',
        ),
      ];
    } else if (userRole == 'admin') {
      menuItems = [
        MenuItem(
          icon: Icons.dashboard,
          label: 'Dashboard',
          route: '/web/admin/dashboard',
        ),
        MenuItem(
          icon: Icons.people,
          label: 'Employees',
          route: '/web/admin/employees',
        ),
        MenuItem(
          icon: Icons.person_add,
          label: 'Create User',
          route: '/web/admin/create-user',
        ),
        MenuItem(
          icon: Icons.group,
          label: 'Patients',
          route: '/web/admin/patients',
        ),
      ];
    }

    return menuItems
        .map(
          (item) => _buildMenuItem(context, item),
        )
        .toList();
  }

  Widget _buildMenuItem(BuildContext context, MenuItem item) {
    final isActive = currentRoute == item.route;

    return Container(
      color: isActive ? Colors.white10 : Colors.transparent,
      child: ListTile(
        leading: Icon(
          item.icon,
          color: isActive ? Colors.white : Colors.white70,
        ),
        title: Text(
          item.label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white70,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () {
          if (!isActive) {
            context.go(item.route);
          }
        },
      ),
    );
  }
}

class MenuItem {
  final IconData icon;
  final String label;
  final String route;

  MenuItem({
    required this.icon,
    required this.label,
    required this.route,
  });
}
