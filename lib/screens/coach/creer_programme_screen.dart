
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/reservation_service.dart';

class CreerProgrammeScreen extends StatefulWidget {
  const CreerProgrammeScreen({super.key});

  @override
  State<CreerProgrammeScreen> createState() =>
      _CreerProgrammeScreenState();
}

class _CreerProgrammeScreenState
    extends State<CreerProgrammeScreen> {

  final ReservationService _reservationService =
  ReservationService();

  late Future<List<Map<String, dynamic>>> _futureAdherents;

  Map<String, dynamic>? _adherentSelectionne;

  final _formKey = GlobalKey<FormState>();

  final _titreController = TextEditingController();
  final _notesController = TextEditingController();

  int _jour = 1;
  bool _saving = false;

  final List<_ExerciceFields> _exercices = [
    _ExerciceFields(),
  ];

  @override
  void initState() {
    super.initState();

    final coachId = FirebaseAuth.instance.currentUser?.uid;

    _futureAdherents = coachId == null
        ? Future.value([])
        : _reservationService.getMesAdherentsInscrits(coachId);
  }

  @override
  void dispose() {
    _titreController.dispose();
    _notesController.dispose();

    for (final exercice in _exercices) {
      exercice.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _adherentSelectionne == null
              ? 'Choisir un adhérent'
              : 'Créer un programme',
        ),
      ),

      body: _adherentSelectionne == null
          ? _buildListeAdherents()
          : _buildFormulaire(),
    );
  }

  // Liste des adhérents
  Widget _buildListeAdherents() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _futureAdherents,

      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return const Center(
            child: Text('Erreur de chargement des adhérents.'),
          );
        }

        final adherents = snapshot.data ?? [];

        if (adherents.isEmpty) {
          return const Center(
            child: Text('Aucun adhérent trouvé.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: adherents.length,

          itemBuilder: (context, index) {
            final adherent = adherents[index];

            final nom =
                '${adherent['prenom'] ?? ''} ${adherent['nom'] ?? ''}';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),

              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.person),
                ),

                title: Text(nom),

                subtitle: Text(
                  adherent['email']?.toString() ?? '',
                ),

                trailing: const Icon(Icons.arrow_forward_ios),

                onTap: () {
                  setState(() {
                    _adherentSelectionne = adherent;
                  });
                },
              ),
            );
          },
        );
      },
    );
  }

  // Formulaire de création
  Widget _buildFormulaire() {
    final adherent = _adherentSelectionne!;

    final nomAdherent =
        '${adherent['prenom'] ?? ''} ${adherent['nom'] ?? ''}';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),

      child: Form(
        key: _formKey,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Adhérent : $nomAdherent',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            TextFormField(
              controller: _titreController,
              decoration: const InputDecoration(
                labelText: 'Titre du programme',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Entrez le titre du programme';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<int>(
              value: _jour,
              decoration: const InputDecoration(
                labelText: 'Jour',
                border: OutlineInputBorder(),
              ),

              items: const [
                DropdownMenuItem(value: 1, child: Text('Lundi')),
                DropdownMenuItem(value: 2, child: Text('Mardi')),
                DropdownMenuItem(value: 3, child: Text('Mercredi')),
                DropdownMenuItem(value: 4, child: Text('Jeudi')),
                DropdownMenuItem(value: 5, child: Text('Vendredi')),
                DropdownMenuItem(value: 6, child: Text('Samedi')),
                DropdownMenuItem(value: 7, child: Text('Dimanche')),
              ],

              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _jour = value;
                  });
                }
              },
            ),

            const SizedBox(height: 20),

            const Text(
              'Exercices',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            ...List.generate(_exercices.length, (index) {
              final exercice = _exercices[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),

                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Exercice ${index + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          if (_exercices.length > 1)
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () {
                                setState(() {
                                  exercice.dispose();
                                  _exercices.removeAt(index);
                                });
                              },
                            ),
                        ],
                      ),

                      TextFormField(
                        controller: exercice.nom,
                        decoration: const InputDecoration(
                          labelText: 'Nom de l’exercice',
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Entrez le nom de l’exercice';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 10),

                      TextFormField(
                        controller: exercice.series,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Nombre de séries',
                        ),
                        validator: _validerNombre,
                      ),

                      const SizedBox(height: 10),

                      TextFormField(
                        controller: exercice.repetitions,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Nombre de répétitions',
                        ),
                        validator: _validerNombre,
                      ),

                      const SizedBox(height: 10),

                      TextFormField(
                        controller: exercice.tempsRepos,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Temps de repos (secondes)',
                        ),
                        validator: _validerNombre,
                      ),
                    ],
                  ),
                ),
              );
            }),

            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _exercices.add(_ExerciceFields());
                });
              },

              icon: const Icon(Icons.add),
              label: const Text('Ajouter un exercice'),
            ),

            const SizedBox(height: 20),

            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes et consignes',
                hintText: 'Échauffement, conseils...',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _enregistrerProgramme,

                icon: const Icon(Icons.save),
                label: Text(
                  _saving
                      ? 'Enregistrement...'
                      : 'Enregistrer le programme',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _validerNombre(String? value) {
    if (value == null || int.tryParse(value) == null ||
        int.parse(value) <= 0) {
      return 'Entrez un nombre valide';
    }
    return null;
  }

  // Enregistrer dans Firestore
  Future<void> _enregistrerProgramme() async {
    if (!_formKey.currentState!.validate()) return;

    final coach = FirebaseAuth.instance.currentUser;

    if (coach == null) return;

    setState(() {
      _saving = true;
    });

    try {
      final exercicesData = _exercices.map((exercice) {
        return {
          'nom': exercice.nom.text.trim(),
          'series': int.parse(exercice.series.text),
          'repetitions': int.parse(exercice.repetitions.text),
          'tempsRepos': int.parse(exercice.tempsRepos.text),
        };
      }).toList();

      await FirebaseFirestore.instance
          .collection('programmes')
          .add({
        'adherentId': _adherentSelectionne!['uid'],
        'coachId': coach.uid,
        'titre': _titreController.text.trim(),
        'jour': _jour,
        'notes': _notesController.text.trim(),
        'exercices': exercicesData,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Programme créé avec succès !'),
        ),
      );

      Navigator.pop(context);

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }
}

// Champs de chaque exercice
class _ExerciceFields {
  final nom = TextEditingController();
  final series = TextEditingController(text: '3');
  final repetitions = TextEditingController(text: '12');
  final tempsRepos = TextEditingController(text: '60');

  void dispose() {
    nom.dispose();
    series.dispose();
    repetitions.dispose();
    tempsRepos.dispose();
  }
}
