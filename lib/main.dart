/// Entry point for the Computer Shop app.
///
/// Initializes Firebase Core and runs the [ShopApp] widget which configures
/// the Material 3 theme and go_router navigation.
library;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase, FirebaseException;
import 'firebase_options.dart' show DefaultFirebaseOptions;
import 'app.dart';
import 'core/services/notification_service.dart';
import 'core/services/cloudinary_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('[MAIN] WidgetsFlutterBinding initialized');

  // Initialize Firebase (handle duplicate-app error on hot restart)
  debugPrint('[MAIN] Initializing Firebase...');
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('[MAIN] Firebase initialized successfully');
  } on FirebaseException catch (e) {
    if (e.code == 'duplicate-app') {
      debugPrint('[MAIN] Firebase already initialized (duplicate-app), continuing');
    } else {
      debugPrint('[MAIN] Firebase init failed: $e');
      _showErrorAndExit(e);
      return;
    }
  } on Exception catch (e) {
    debugPrint('[MAIN] Firebase init failed: $e');
    _showErrorAndExit(e);
    return;
  }

  // Initialize notification service
  debugPrint('[MAIN] Initializing notification service...');
  final notificationService = NotificationService();
  await notificationService.initialize();
  debugPrint('[MAIN] Notification service initialized');

  // Initialize Cloudinary service (optional - gracefully handles missing .env)
  debugPrint('[MAIN] Initializing Cloudinary service...');
  final cloudinaryService = CloudinaryService.instance;
  final cloudinaryOk = await cloudinaryService.initialize();
  if (cloudinaryOk) {
    debugPrint('[MAIN] Cloudinary service initialized');
  } else {
    debugPrint('[MAIN] Cloudinary service not configured (missing .env or credentials) - image upload will be disabled');
  }

  debugPrint('[MAIN] Running ShopApp...');
  runApp(const ShopApp());
}

void _showErrorAndExit(Exception e) {
  runApp(
    MaterialApp(
      title: 'Computer Shop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.red,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Failed to initialize app',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Firebase initialization failed: ${e.toString()}',
                  style: const TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => main(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}