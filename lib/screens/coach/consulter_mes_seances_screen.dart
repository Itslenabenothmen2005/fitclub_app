
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../data/admin_store.dart';
import '../../models/seance.dart';
import '../../theme/app_theme.dart';

class ConsulterMesSeancesScreen extends StatelessWidget {
  const ConsulterMesSeancesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;
    final coachId = FirebaseAuth.instance.currentUser?.uid;

    if (coachId == null) {
      return const Scaffold(
        body: Center(child: Text('Utilisateur non connecté')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes séances'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.primaryDark,
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, child) {
          final seances = store.seances
              .where((s) => s.coachId == coachId)
              .toList();

          if (seances.isEmpty) {
            return const Center(
              child: Text('Aucune séance pour le moment'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: seances.length,
            itemBuilder: (context, index) {
              final Seance seance = seances[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(
                    Icons.fitness_center,
                    color: AppColors.accent,
                  ),
                  title: Text(seance.type),
                  subtitle: Text(
                    '${seance.date.day}/${seance.date.month}/${seance.date.year}'
                        ' à ${seance.heure}\n'
                        'Durée : ${seance.dureeMinutes} minutes\n'
                        'Inscrits : ${seance.inscrits}/${seance.nbMax}',
                  ),
                  isThreeLine: true,
                  trailing: Icon(
                    seance.complete
                        ? Icons.event_busy
                        : Icons.event_available,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
