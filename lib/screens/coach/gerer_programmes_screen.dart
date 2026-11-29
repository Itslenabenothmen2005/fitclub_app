
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../theme/app_theme.dart';
import 'creer_programme_screen.dart';
import 'modifier_programme_screen.dart';

class GererProgrammesScreen extends StatelessWidget {
  const GererProgrammesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final coachId = FirebaseAuth.instance.currentUser?.uid;

    if (coachId == null) {
      return const Scaffold(
        body: Center(
          child: Text('Utilisateur non connecté'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gérer les programmes'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.primaryDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryDark,
        ),
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('programmes')
            .where('coachId', isEqualTo: coachId)
            .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Erreur lors du chargement des programmes.',
              ),
            );
          }

          final programmes = snapshot.data?.docs ?? [];

          if (programmes.isEmpty) {
            return const Center(
              child: Text('Aucun programme disponible.'),
            );
          }

          // Regrouper les programmes par adhérent
          final Map<String,
              List<QueryDocumentSnapshot<Map<String, dynamic>>>>
          programmesParAdherent = {};

          for (final doc in programmes) {
            final adherentId =
                doc.data()['adherentId']?.toString() ?? '';

            programmesParAdherent
                .putIfAbsent(adherentId, () => []);

            programmesParAdherent[adherentId]!.add(doc);
          }

          // Trier selon le jour
          for (final liste in programmesParAdherent.values) {
            liste.sort((a, b) {
              final jourA =
                  int.tryParse(a.data()['jour'].toString()) ?? 0;

              final jourB =
                  int.tryParse(b.data()['jour'].toString()) ?? 0;

              return jourA.compareTo(jourB);
            });
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final entry in programmesParAdherent.entries)
                _AdherentProgrammesSection(
                  adherentId: entry.key,
                  programmes: entry.value,
                ),
            ],
          );
        },
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.primaryDark,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreerProgrammeScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Ajouter un programme'),
      ),
    );
  }
}

// Section de chaque adhérent
class _AdherentProgrammesSection extends StatelessWidget {
  const _AdherentProgrammesSection({
    required this.adherentId,
    required this.programmes,
  });

  final String adherentId;

  final List<QueryDocumentSnapshot<Map<String, dynamic>>>
  programmes;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
      future: adherentId.isEmpty
          ? Future.value(null)
          : FirebaseFirestore.instance
          .collection('users')
          .doc(adherentId)
          .get(),

      builder: (context, snapshot) {
        final userData = snapshot.data?.data();

        final nomAdherent = userData == null
            ? 'Adhérent inconnu'
            : '${userData['prenom'] ?? ''} '
            '${userData['nom'] ?? ''}'.trim();

        final email = userData?['email']?.toString() ?? '';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            child: Column(
              children: [
                // Nom et email de l'adhérent
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 19,
                      child: Icon(
                        Icons.person,
                        size: 21,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nomAdherent,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          if (email.isNotEmpty)
                            Text(
                              email,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

                const Divider(height: 14),

                // Liste des programmes
                for (int i = 0; i < programmes.length; i++)
                  _ProgrammeItem(
                    document: programmes[i],
                    last: i == programmes.length - 1,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Ligne d'un programme
class _ProgrammeItem extends StatelessWidget {
  const _ProgrammeItem({
    required this.document,
    required this.last,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> document;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final programme = document.data();

    final titre =
        programme['titre']?.toString() ?? 'Sans titre';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Icon(
                Icons.fitness_center,
                size: 19,
                color: AppColors.accent,
              ),

              const SizedBox(width: 9),

              Expanded(
                child: Text(
                  titre,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              // Consulter
              IconButton(
                tooltip: 'Consulter',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(
                  minWidth: 36,
                  minHeight: 36,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.visibility_outlined,
                  size: 20,
                ),
                color: AppColors.accent,
                onPressed: () {
                  _consulterProgramme(context, programme);
                },
              ),

              // Modifier
              IconButton(
                tooltip: 'Modifier',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(
                  minWidth: 36,
                  minHeight: 36,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 20,
                ),
                color: AppColors.accent,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ModifierProgrammeScreen(
                        programmeId: document.id,
                        programme: programme,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        if (!last)
          Divider(
            height: 5,
            color: AppColors.border,
          ),
      ],
    );
  }
}

// Consulter les détails du programme
void _consulterProgramme(
    BuildContext context,
    Map<String, dynamic> programme,
    ) {
  final exercices = programme['exercices'] is List
      ? programme['exercices'] as List
      : [];

  final adherentId =
      programme['adherentId']?.toString() ?? '';

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(
          programme['titre']?.toString() ?? 'Programme',
        ),

        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Informations de l'adhérent
                FutureBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
                  future: adherentId.isEmpty
                      ? null
                      : FirebaseFirestore.instance
                      .collection('users')
                      .doc(adherentId)
                      .get(),

                  builder: (context, userSnapshot) {
                    final userData =
                    userSnapshot.data?.data();

                    if (userSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Text(
                        'Chargement de l’adhérent...',
                      );
                    }

                    if (userData == null) {
                      return const Text(
                        'Adhérent introuvable',
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Adhérent : '
                              '${userData['prenom'] ?? ''} '
                              '${userData['nom'] ?? ''}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        Text(
                          'Email : ${userData['email'] ?? ''}',
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 12),

                Text(
                  'Jour : ${programme['jour'] ?? '-'}',
                ),

                const Divider(),

                const Text(
                  'Exercices :',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                if (exercices.isEmpty)
                  const Text('Aucun exercice.'),

                for (final exercice in exercices)
                  if (exercice is Map) ...[
                    Text(
                      exercice['nom']?.toString() ?? 'Exercice',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    Text(
                      'Séries : ${exercice['series'] ?? '-'}',
                    ),

                    Text(
                      'Répétitions : '
                          '${exercice['repetitions'] ?? '-'}',
                    ),

                    Text(
                      'Temps de repos : '
                          '${exercice['tempsRepos'] ?? 'Non précisé'}'
                          '${exercice['tempsRepos'] == null ? '' : ' secondes'}',
                    ),

                    const SizedBox(height: 10),
                  ],

                const Divider(),

                const Text(
                  'Notes :',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  programme['notes']?.toString() ??
                      'Aucune note.',
                ),
              ],
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      );
    },
  );
}
