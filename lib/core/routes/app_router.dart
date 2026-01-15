// lib/core/routes/app_router.dart - Updated with role-based routing
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../presentation/screens/splash/splash_screen.dart';
import '../../presentation/screens/auth/login_screen.dart';
import '../../presentation/screens/auth/register_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/doctors/doctors_list_screen.dart';
import '../../presentation/screens/doctors/doctor_slots_screen.dart';
import '../../presentation/screens/appointments/appointments_list_screen.dart';
import '../../presentation/screens/appointments/book_appointment_screen.dart';
import '../../presentation/screens/appointments/booking_confirm_screen.dart';
import '../../presentation/screens/lab/lab_tests_screen.dart';
import '../../presentation/screens/profile/profile_screen.dart';
import '../../presentation/web/dashboard/web_dashboard_screen.dart';
import '../../presentation/web/auth/web_login_screen.dart';
import '../../presentation/web/schedule/web_schedule_screen.dart';
import '../../presentation/web/appointments/web_appointments_screen.dart';
import '../../presentation/web/lab_results/web_lab_results_screen.dart';
import '../../presentation/web/patients/web_patients_screen.dart';
import '../../presentation/web/patients/patient_details_screen.dart';
import '../../presentation/web/admin/seed_data_page.dart';
// Lab Technician screens
import '../../presentation/web/lab_tech/lab_tech_dashboard_screen.dart';
import '../../presentation/web/lab_tech/lab_tech_tests_screen.dart';
import '../../presentation/web/lab_results/lab_result_entry_screen.dart';
// Admin screens
import '../../presentation/web/admin/admin_dashboard_screen.dart';
import '../../presentation/web/admin/admin_employees_screen.dart';
import '../../presentation/web/admin/admin_patients_screen.dart';
import '../../presentation/web/admin/admin_create_user_screen.dart';
import '../../presentation/web/admin/admin_edit_patient_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: kIsWeb ? '/web/auth' : '/',
    redirect: (context, state) async {
      final user = FirebaseAuth.instance.currentUser;
      final isLoggedIn = user != null;
      
      // Web portal authentication guard
      if (kIsWeb) {
        final isWebAuthPath = state.matchedLocation == '/web/auth';
        final location = state.matchedLocation;
        
        // If not logged in and trying to access protected web route, redirect to login
        if (!isLoggedIn && !isWebAuthPath) {
          return '/web/auth';
        }
        
        // Get user role from Firestore if logged in
        String? userRole;
        if (isLoggedIn) {
          try {
            final userDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get();
            
            if (userDoc.exists) {
              userRole = userDoc.data()?['role'] as String?;
            }
          } catch (e) {
            debugPrint('Error fetching user role: $e');
          }
        }
        
        // If logged in and trying to access login, redirect based on role
        if (isLoggedIn && isWebAuthPath && userRole != null) {
          // Redirect to appropriate dashboard based on role
          switch (userRole) {
            case 'doctor':
              return '/web/dashboard';
            case 'lab_technician':
              return '/web/lab-tech/dashboard';
            case 'admin':
              return '/web/admin/dashboard';
            default:
              return '/web/dashboard';
          }
        }
        
        // Role-based route protection for protected routes
        if (isLoggedIn && userRole != null) {
          // Only doctors can access doctor dashboard
          if (location == '/web/dashboard' && userRole != 'doctor') {
            switch (userRole) {
              case 'admin':
                return '/web/admin/dashboard';
              case 'lab_technician':
                return '/web/lab-tech/dashboard';
              default:
                return '/web/auth';
            }
          }
          
          // Only lab technicians can access lab tech dashboard
          if (location.startsWith('/web/lab-tech/') && userRole != 'lab_technician') {
            switch (userRole) {
              case 'doctor':
                return '/web/dashboard';
              case 'admin':
                return '/web/admin/dashboard';
              default:
                return '/web/auth';
            }
          }
          
          // Only admins can access admin dashboard
          if (location.startsWith('/web/admin/') && userRole != 'admin') {
            switch (userRole) {
              case 'doctor':
                return '/web/dashboard';
              case 'lab_technician':
                return '/web/lab-tech/dashboard';
              default:
                return '/web/auth';
            }
          }
        }
      }
      
      return null; // No redirect needed
    },
    routes: [
      // Mobile Routes
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/doctors',
        builder: (context, state) => const DoctorsListScreen(),
      ),
      GoRoute(
        path: '/appointments',
        builder: (context, state) => const AppointmentsListScreen(),
      ),
      GoRoute(
        path: '/doctor-slots/:doctorId',
        builder: (context, state) {
          final doctorId = state.pathParameters['doctorId']!;
          return DoctorSlotsScreen(doctorId: doctorId);
        },
      ),
      GoRoute(
        path: '/book-appointment',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return BookAppointmentScreen(
            doctorId: extra?['doctorId'] ?? '',
            selectedDate: extra?['selectedDate'],
            selectedTime: extra?['selectedTime'],
          );
        },
      ),
      GoRoute(
        path: '/booking-confirm',
        builder: (context, state) => const BookingConfirmScreen(),
      ),
      GoRoute(
        path: '/lab-tests',
        builder: (context, state) => const LabTestsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),

      // Web Portal Routes - Doctor
      GoRoute(
        path: '/web/auth',
        builder: (context, state) => const WebLoginScreen(),
      ),
      GoRoute(
        path: '/web/dashboard',
        builder: (context, state) => const WebDashboardScreen(),
      ),
      GoRoute(
        path: '/web/appointments',
        builder: (context, state) => const WebAppointmentsScreen(),
      ),
      GoRoute(
        path: '/web/lab_results',
        builder: (context, state) => const WebLabResultsScreen(),
      ),
      GoRoute(
        path: '/web/schedule',
        builder: (context, state) => const WebScheduleScreen(),
      ),
      GoRoute(
        path: '/web/patients',
        builder: (context, state) => const WebPatientsScreen(),
      ),
      GoRoute(
        path: '/web/patient/:patientId/:appointmentId',
        builder: (context, state) {
          final patientId = state.pathParameters['patientId']!;
          final appointmentId = state.pathParameters['appointmentId']!;
          return PatientDetailsScreen(
            patientId: patientId,
            appointmentId: appointmentId,
          );
        },
      ),
      
      // Lab Technician Routes
      GoRoute(
        path: '/web/lab-tech/dashboard',
        builder: (context, state) => const LabTechDashboardScreen(),
      ),
      GoRoute(
        path: '/web/lab-tech/tests',
        builder: (context, state) => const LabTechTestsScreen(),
      ),
      GoRoute(
        path: '/web/lab-tech/result-entry/:resultId',
        builder: (context, state) {
          final resultId = state.pathParameters['resultId']!;
          return LabResultEntryScreen(resultId: resultId);
        },
      ),
      
      // Admin Routes
      GoRoute(
        path: '/web/admin/dashboard',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/web/admin/employees',
        builder: (context, state) => const AdminEmployeesScreen(),
      ),
      GoRoute(
        path: '/web/admin/patients',
        builder: (context, state) => const AdminPatientsScreen(),
      ),
      GoRoute(
        path: '/web/admin/create-user',
        builder: (context, state) => const AdminCreateUserScreen(),
      ),
      GoRoute(
        path: '/web/admin/edit-patient/:patientId',
        builder: (context, state) {
          final patientId = state.pathParameters['patientId']!;
          return AdminEditPatientScreen(patientId: patientId);
        },
      ),
      
      // Utility Routes
      GoRoute(
        path: '/web/admin/seed',
        builder: (context, state) => const SeedDataPage(),
      ),
    ],
  );
});