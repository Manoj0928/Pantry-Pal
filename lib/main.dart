import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'data/local_store.dart';
import 'data/pantry_repository.dart';
import 'services/pantry_sync_service.dart';
import 'state/pantry_state.dart';
import 'state/theme_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;

  // Initialize Firebase with platform-specific configuration.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    firebaseReady = true;
    debugPrint('Firebase initialized successfully.');
  } catch (error) {
    debugPrint('Firebase initialization failed: $error');
  }

  // Initialize local storage.
  final localStore = LocalStore();
  await localStore.initialize();

  // Initialize the pantry repository.
  final repository = PantryRepository(localStore);
  await repository.seed();

  // Initialize application state.
  final pantryState = PantryState(
    repository,
    localStore,
    PantrySyncService(localStore),
  );

  final themeState = ThemeState();

  // Load saved theme preferences and pantry data.
  await themeState.load();
  await pantryState.load();

  // Restore cloud data only when Firebase has a signed-in user.
  if (firebaseReady && FirebaseAuth.instance.currentUser != null) {
    unawaited(pantryState.syncWhenAuthenticated());
  }

  // Start the application.
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<PantryState>.value(value: pantryState),
        ChangeNotifierProvider<ThemeState>.value(value: themeState),
      ],
      child: PantryPalApp(firebaseReady: firebaseReady),
    ),
  );
}
