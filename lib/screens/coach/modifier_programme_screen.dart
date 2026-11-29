
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ModifierProgrammeScreen extends StatefulWidget {
  const ModifierProgrammeScreen({
    super.key,
    required this.programmeId,
    required this.programme,
  });

  final String programmeId;
  final Map<String, dynamic> programme;

  @override
  State<ModifierProgrammeScreen> createState() =>
      _ModifierProgrammeScreenState();
}

class _ModifierProgrammeScreenState
    extends State<ModifierProgrammeScreen> {

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titreController;
  late final TextEditingController _notesController;

  late int _jour;
  late List<_ModifierExerciceFields> _exercices;
  late Future<String> _futureNomAdherent;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _titreController = TextEditingController(
      text: widget.programme['titre']?.toString() ?? '',
    );

    _notesController = TextEditingController(
      text: widget.programme['notes']?.toString() ?? '',
    );

    _jour = int.tryParse(
      widget.programme['jour']?.toString() ?? '',
    ) ?? 1;

    if (_jour < 1 || _jour > 7) {
      _jour = 1;
    }

    _futureNomAdherent = _chargerNomAdherent(
      widget.programme['adherentId']?.toString() ?? '',
    );

    _exercices = [];

    final rawExercices = widget.programme['exercices'];

    if (rawExercices is List) {
      for (final item in rawExercices) {
        if (item is Map) {
          _exercices.add(
            _ModifierExerciceFields(
              nom: item['nom']?.toString() ?? '',
              series: (item['series'] ?? 3).toString(),
              repetitions: (item['repetitions'] ?? 12).toString(),
              tempsRepos: (item['tempsRepos'] ?? 60).toString(),
            ),
          );
        }
      }
    }

    if (_exercices.isEmpty) {
      _exercices.add(_ModifierExerciceFields());
    }
  }

  Future<String> _chargerNomAdherent(String adherentId) async {
    if (adherentId.isEmpty) return 'Adhérent inconnu';

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(adherentId)
        .get();

    final data = snapshot.data();

    if (data == null) return 'Adhérent inconnu';

    return '${data['prenom'] ?? ''} ${data['nom'] ?? ''}'.trim();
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
        title: const Text('Modifier le programme'),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Form(
          key: _formKey,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Adhérent
              FutureBuilder<String>(
                future: _futureNomAdherent,
                builder: (context, snapshot) {
                  final nom = snapshot.data ??
                      'Chargement de l’adhérent...';

                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.person),
                      title: const Text('Adhérent'),
                      subtitle: Text(nom),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              // Titre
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

              // Jour
              DropdownButtonFormField<int>(
                value: _jour,
                decoration: const InputDecoration(
                  labelText: 'Jour',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Jour 1')),
                  DropdownMenuItem(value: 2, child: Text('Jour 2')),
                  DropdownMenuItem(value: 3, child: Text('Jour 3')),
                  DropdownMenuItem(value: 4, child: Text('Jour 4')),
                  DropdownMenuItem(value: 5, child: Text('Jour 5')),
                  DropdownMenuItem(value: 6, child: Text('Jour 6')),
                  DropdownMenuItem(value: 7, child: Text('Jour 7')),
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
                    _exercices.add(_ModifierExerciceFields());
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
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _modifierProgramme,
                  icon: const Icon(Icons.save),
                  label: Text(
                    _saving
                        ? 'Enregistrement...'
                        : 'Enregistrer les modifications',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _validerNombre(String? value) {
    final nombre = int.tryParse(value ?? '');

    if (nombre == null || nombre <= 0) {
      return 'Entrez un nombre valide';
    }

    return null;
  }

  // Modifier le document existant
  Future<void> _modifierProgramme() async {
    if (!_formKey.currentState!.validate()) return;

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
          .doc(widget.programmeId)
          .update({
        'titre': _titreController.text.trim(),
        'jour': _jour,
        'notes': _notesController.text.trim(),
        'exercices': exercicesData,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Programme modifié avec succès !'),
        ),
      );

      Navigator.pop(context, true);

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

// Champs d'un exercice
class _ModifierExerciceFields {
  _ModifierExerciceFields({
    String nom = '',
    String series = '3',
    String repetitions = '12',
    String tempsRepos = '60',
  }) {
    this.nom.text = nom;
    this.series.text = series;
    this.repetitions.text = repetitions;
    this.tempsRepos.text = tempsRepos;
  }

  final nom = TextEditingController();
  final series = TextEditingController();
  final repetitions = TextEditingController();
  final tempsRepos = TextEditingController();

  void dispose() {
    nom.dispose();
    series.dispose();
    repetitions.dispose();
    tempsRepos.dispose();
  }
}
