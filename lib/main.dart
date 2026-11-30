import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('1. main démarré');

  // On dessine tout de suite : si tu vois ce texte, le rendu fonctionne.
  runApp(const _Demarrage());

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 15));
    debugPrint('2. Firebase OK');
    runApp(const FitClubApp());
  } catch (e, st) {
    debugPrint('2. ERREUR Firebase : $e\n$st');
    runApp(_Demarrage(erreur: '$e'));
  }
}

class _Demarrage extends StatelessWidget {
  const _Demarrage({this.erreur});
  final String? erreur;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: erreur == null
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Démarrage de FitClub...'),
                    ],
                  )
                : Text('Erreur au démarrage :\n$erreur'),
          ),
        ),
      ),
    );
  }
}

class FitClubApp extends StatelessWidget {
  const FitClubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}