// // lib/main.dart - Updated with Firebase initialization
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'core/theme/app_theme.dart';
// import 'core/routes/app_router.dart';

// /// This is the entry point of your app
// /// We initialize Firebase here before anything else runs
// void main() async {
//   void checkAuthState() {
//     FirebaseAuth.instance.authStateChanges().listen((User? user) {
//       if (user == null) {
//         print('🔵 AUTH STATE: User is signed OUT');
//       } else {
//         print('🔵 AUTH STATE: User is signed IN');
//         print('   - UID: ${user.uid}');
//         print('   - Email: ${user.email}');
//         print('   - Display Name: ${user.displayName}');
//       }
//   });
//   }
//   // This line is required before calling any async operations in main()
//   // It ensures Flutter is fully initialized
//   WidgetsFlutterBinding.ensureInitialized();
  
//   try {
//     // Initialize Firebase
//     // This connects your app to the Firebase project
//     // The options come from google-services.json (Android) and GoogleService-Info.plist (iOS)
//     await Firebase.initializeApp();
    
//     print('Firebase initialized successfully');
//   } catch (e) {
//     print('Error initializing Firebase: $e');
//     // In production, you might want to show an error screen here
//   }

//   checkAuthState();
  
//   // Start the app with Riverpod for state management
//   runApp(const ProviderScope(child: MyApp()));
// }

// class MyApp extends ConsumerWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final router = ref.watch(routerProvider);
    
//     return MaterialApp.router(
//       debugShowCheckedModeBanner: false,
//       title: 'Halis - Hospital Booking',
//       theme: AppTheme.lightTheme,
//       routerConfig: router,
//     );
//   }
// }
// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/theme/app_theme.dart';
import 'core/routes/app_router.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Halis - Hospital Booking',
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}