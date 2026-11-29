
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../theme/app_theme.dart';
import '../../services/reservation_service.dart';

class MesAdherentsScreen extends StatefulWidget {
  const MesAdherentsScreen({super.key});

  @override
  State<MesAdherentsScreen> createState() =>
      _MesAdherentsScreenState();
}

class _MesAdherentsScreenState extends State<MesAdherentsScreen> {
  late Future<List<Map<String, dynamic>>> adherentsFuture;

  @override
  void initState() {
    super.initState();

    final coach = FirebaseAuth.instance.currentUser;

    adherentsFuture = coach == null
        ? Future.value([])
        : ReservationService().getMesAdherentsInscrits(coach.uid);
  }

  String _formatDate(dynamic date) {
    DateTime? dateTime;

    if (date is Timestamp) {
      dateTime = date.toDate();
    } else if (date is DateTime) {
      dateTime = date;
    }

    if (dateTime == null) return 'Non disponible';

    return '${dateTime.day.toString().padLeft(2, '0')}/'
        '${dateTime.month.toString().padLeft(2, '0')}/'
        '${dateTime.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          'Mes adhérents',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.primaryDark,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 28),
            const Text(
              'Liste des adhérents',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: adherentsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Erreur : ${snapshot.error}'),
                    );
                  }

                  final adherents = snapshot.data ?? [];

                  if (adherents.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 75,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Aucun adhérent pour le moment',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Les adhérents inscrits à vos séances apparaîtront ici.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: adherents.length,
                    itemBuilder: (context, index) {
                      final adherent = adherents[index];

                      final prenom = adherent['prenom'] ?? '';
                      final nom = adherent['nom'] ?? '';
                      final email = adherent['email'] ?? '';

                      final List seances =
                          adherent['seances'] ?? [];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        color: Colors.white,
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$prenom $nom',
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 14),

                              _info(
                                Icons.email_outlined,
                                email.toString().isEmpty
                                    ? 'Email : Non disponible'
                                    : 'Email : $email',
                              ),

                              const Divider(height: 24),

                              ...seances.map((seance) {
                                return Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    _info(
                                      Icons.fitness_center,
                                      'Séance : ${seance['type']}',
                                    ),
                                    _info(
                                      Icons.calendar_today_outlined,
                                      'Date : ${_formatDate(seance['date'])}',
                                    ),
                                    _info(
                                      Icons.access_time,
                                      'Heure : ${seance['heure']}',
                                    ),
                                    _info(
                                      Icons.timer_outlined,
                                      'Durée : ${seance['dureeMinutes'] ?? 0} minutes',
                                    ),
                                    const Divider(height: 20),
                                  ],
                                );
                              }),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(
            icon,
            size: 19,
            color: AppColors.accent,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
