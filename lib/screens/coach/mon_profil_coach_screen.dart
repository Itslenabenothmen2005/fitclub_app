
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/user_profile.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';

class MonProfilCoachScreen extends StatefulWidget {
  const MonProfilCoachScreen({super.key});

  @override
  State<MonProfilCoachScreen> createState() =>
      _MonProfilCoachScreenState();
}

class _MonProfilCoachScreenState
    extends State<MonProfilCoachScreen> {
  final UserService _userService = UserService();

  final TextEditingController _prenomController =
  TextEditingController();

  final TextEditingController _nomController =
  TextEditingController();

  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _prenomController.dispose();
    _nomController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile(String uid) async {
    if (_prenomController.text
        .trim()
        .isEmpty ||
        _nomController.text
            .trim()
            .isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir tous les champs.'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await _userService.updateProfile(
        uid: uid,
        prenom: _prenomController.text,
        nom: _nomController.text,
      );

      if (!mounted) return;

      setState(() {
        _isEditing = false;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil modifié avec succès !'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(
          child: Text('Utilisateur non connecté.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon profil'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.primaryDark,
      ),

      body: StreamBuilder<UserProfile?>(
        stream: _userService.watchProfile(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Erreur lors du chargement du profil.',
              ),
            );
          }

          final profile = snapshot.data;

          if (profile == null) {
            return const Center(
              child: Text('Profil introuvable.'),
            );
          }

          if (!_isEditing) {
            _prenomController.text = profile.prenom;
            _nomController.text = profile.nom;
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const SizedBox(height: 15),

                      // Photo de profil
                      const CircleAvatar(
                        radius: 48,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          Icons.person,
                          size: 55,
                          color: AppColors.primaryDark,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Nom du coach
                      Text(
                        '${profile.prenom} ${profile.nom}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Coach',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),

                      // Informations personnelles
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Informations personnelles',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.border,
                          ),
                        ),
                        child: Column(
                          children: [
                            if (_isEditing) ...[
                              _editField(
                                'Prénom',
                                _prenomController,
                                Icons.person_outline,
                              ),
                              const SizedBox(height: 18),
                              _editField(
                                'Nom',
                                _nomController,
                                Icons.person_outline,
                              ),
                            ] else ...[
                              _infoRow(
                                'Prénom',
                                profile.prenom,
                                Icons.person_outline,
                              ),
                              const Divider(height: 28),
                              _infoRow(
                                'Nom',
                                profile.nom,
                                Icons.person_outline,
                              ),
                            ],

                            const Divider(height: 28),

                            _infoRow(
                              'Adresse e-mail',
                              profile.email,
                              Icons.email_outlined,
                            ),

                            const Divider(height: 28),

                            _infoRow(
                              'Rôle',
                              profile.role?.label ?? 'Non défini',
                              Icons.badge_outlined,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Boutons en bas à droite
              Padding(
                padding: const EdgeInsets.only(
                  right: 20,
                  bottom: 20,
                  left: 20,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _isEditing
                      ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: _isSaving
                            ? null
                            : () {
                          setState(() {
                            _isEditing = false;
                          });
                        },
                        child: const Text('Annuler'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () => _saveProfile(uid),
                        icon: const Icon(
                          Icons.save,
                          size: 17,
                        ),
                        label: Text(
                          _isSaving
                              ? 'Enregistrement...'
                              : 'Enregistrer',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.primaryDark,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  )
                      : TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _isEditing = true;
                      });
                    },
                    icon: const Icon(
                      Icons.edit,
                      size: 17,
                    ),
                    label: const Text('Modifier'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _infoRow(
      String label,
      String value,
      IconData icon,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          color: AppColors.accent,
          size: 23,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value.isEmpty ? '-' : value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _editField(
      String label,
      TextEditingController controller,
      IconData icon,
      ) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
