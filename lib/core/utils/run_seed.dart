// lib/core/utils/run_seed.dart
// Run this file to seed the database: dart lib/core/utils/run_seed.dart
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'seed_database.dart';
import '../../../firebase_options.dart';

void main() async {
  // Initialize Firebase before seeding
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('\n🌱 Starting Database Seeding Process...\n');
  
  final seeder = DatabaseSeeder();
  try {
    await seeder.seedDatabase();
  } catch (e) {
    print('❌ Seeding failed: $e');
  }
  
  // Exit after seeding is complete
  exit(0);
}
