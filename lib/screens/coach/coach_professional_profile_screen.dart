import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/coach.dart';
import '../../services/coach_profile_service.dart';
import '../../theme/app_theme.dart';

class CoachProfessionalProfileScreen extends StatefulWidget {
  const CoachProfessionalProfileScreen({super.key});

  @override
  State<CoachProfessionalProfileScreen> createState() =>
      _CoachProfessionalProfileScreenState();
}

class _CoachProfessionalProfileScreenState
    extends State<CoachProfessionalProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = CoachProfileService();
  final _picker = ImagePicker();
  final _nameController = TextEditingController();
  final _specialitesController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _anneesController = TextEditingController();
  final _experiencesController = TextEditingController();
  final _diplomesController = TextEditingController();
  final _linkedinController = TextEditingController();

  late final String _uid;
  late final Future<Coach> _coachFuture;
  Coach? _coach;
  Uint8List? _photoBytes;
  String? _photoContentType;
  bool _controllersInitialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _uid = user?.uid ?? '';
    _coachFuture = user == null
        ? Future<Coach>.error(
            const CoachProfileFailure('Aucun compte coach connecté.'),
          )
        : _service.loadForAccount(
            uid: user.uid,
            email: user.email ?? '',
            emailVerified: user.emailVerified,
          );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _specialitesController.dispose();
    _descriptionController.dispose();
    _anneesController.dispose();
    _experiencesController.dispose();
    _diplomesController.dispose();
    _linkedinController.dispose();
    super.dispose();
  }

  void _initializeControllers(Coach coach) {
    if (_controllersInitialized) return;
    _coach = coach;
    _nameController.text = coach.nomComplet.trim();
    _specialitesController.text = coach.specialites.join(', ');
    _descriptionController.text = coach.description;
    _anneesController.text = coach.anneesExperience?.toString() ?? '';
    _experiencesController.text = coach.experiencesProfessionnelles;
    _diplomesController.text = coach.diplomesCertifications;
    _linkedinController.text = coach.linkedinUrl;
    _controllersInitialized = true;
  }

  Future<void> _pickPhoto() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (image == null) return;

      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) {
        _showMessage('La photo sélectionnée est vide.');
        return;
      }

      setState(() {
        _photoBytes = bytes;
        _photoContentType =
            image.mimeType ??
            switch (image.name.split('.').last.toLowerCase()) {
              'png' => 'image/png',
              'webp' => 'image/webp',
              _ => 'image/jpeg',
            };
      });
    } catch (error) {
      _showMessage('Impossible de charger cette photo : $error');
    }
  }

  String? _validateExperience(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final years = int.tryParse(text);
    if (years == null || years < 0) {
      return 'Indiquez un nombre entier positif ou nul.';
    }
    return null;
  }

  String? _validateLinkedIn(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        (uri.host != 'linkedin.com' &&
            uri.host != 'www.linkedin.com' &&
            !uri.host.endsWith('.linkedin.com'))) {
      return 'Indiquez une URL LinkedIn valide (https://www.linkedin.com/…).';
    }
    return null;
  }

  List<String> _parseSpecialites(String value) {
    final unique = <String>{};
    for (final item in value.split(RegExp('[,;]'))) {
      final trimmed = item.trim();
      if (trimmed.isNotEmpty) unique.add(trimmed);
    }
    return unique.toList();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final coach = _coach;
    if (coach == null) return;

    setState(() => _saving = true);
    try {
      final updated = await _service.saveProfessionalInfo(
        coach: coach,
        ownerUid: _uid,
        specialites: _parseSpecialites(_specialitesController.text),
        description: _descriptionController.text.trim(),
        anneesExperience: _anneesController.text.trim().isEmpty
            ? null
            : int.parse(_anneesController.text.trim()),
        experiencesProfessionnelles: _experiencesController.text.trim(),
        diplomesCertifications: _diplomesController.text.trim(),
        linkedinUrl: _linkedinController.text.trim(),
        photoBytes: _photoBytes,
        photoContentType: _photoContentType,
      );
      if (!mounted) return;
      setState(() {
        _coach = updated;
        _photoBytes = null;
        _photoContentType = null;
        _saving = false;
      });
      _showMessage('Votre profil professionnel a été enregistré.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Échec de l’enregistrement : $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _photo(Coach coach) {
    final image = _photoBytes != null
        ? Image.memory(_photoBytes!, fit: BoxFit.cover)
        : coach.photoUrl == null || coach.photoUrl!.isEmpty
        ? null
        : Image.network(
            coach.photoUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _photoPlaceholder(),
          );

    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _saving ? null : _pickPhoto,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                ClipOval(
                  child: SizedBox(
                    width: 132,
                    height: 132,
                    child: image ?? _photoPlaceholder(),
                  ),
                ),
                CircleAvatar(
                  radius: 21,
                  backgroundColor: AppColors.primary,
                  child: Icon(
                    Icons.photo_camera_outlined,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _saving ? null : _pickPhoto,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(
              _photoBytes == null && (coach.photoUrl?.isNotEmpty ?? false)
                  ? 'Modifier la photo'
                  : 'Choisir une photo',
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoPlaceholder() => Container(
    color: AppColors.primary.withValues(alpha: 0.18),
    alignment: Alignment.center,
    child: const Icon(
      Icons.person_outline,
      size: 64,
      color: AppColors.primaryDark,
    ),
  );

  Widget _sectionTitle(String title, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Icon(icon, color: AppColors.accent),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );

  Widget _field({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? hint,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        alignLabelWithHint: maxLines > 1,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _form(Coach coach) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _photo(coach),
          const SizedBox(height: 20),
          _sectionTitle('Présentation personnelle', Icons.person_outline),
          _field(
            label: 'Nom et prénom',
            controller: _nameController,
            icon: Icons.badge_outlined,
            readOnly: true,
          ),
          const SizedBox(height: 14),
          _field(
            label: 'Biographie',
            controller: _descriptionController,
            icon: Icons.notes_outlined,
            hint: 'Présentez votre approche et votre accompagnement.',
            maxLines: 5,
          ),
          const SizedBox(height: 22),
          _sectionTitle('Informations professionnelles', Icons.work_outline),
          _field(
            label: 'Spécialités sportives',
            controller: _specialitesController,
            icon: Icons.fitness_center,
            hint: 'Ex. : Fitness, musculation, cardio',
          ),
          const SizedBox(height: 14),
          _field(
            label: "Années d'expérience",
            controller: _anneesController,
            icon: Icons.timeline_outlined,
            keyboardType: TextInputType.number,
            validator: _validateExperience,
          ),
          const SizedBox(height: 14),
          _field(
            label: 'Expériences professionnelles',
            controller: _experiencesController,
            icon: Icons.business_center_outlined,
            hint: 'Décrivez vos expériences et votre parcours.',
            maxLines: 4,
          ),
          const SizedBox(height: 14),
          _field(
            label: 'Diplômes et certifications',
            controller: _diplomesController,
            icon: Icons.workspace_premium_outlined,
            hint: 'Indiquez vos diplômes et certifications.',
            maxLines: 3,
          ),
          const SizedBox(height: 14),
          _field(
            label: 'Lien LinkedIn',
            controller: _linkedinController,
            icon: Icons.link,
            hint: 'https://www.linkedin.com/in/…',
            keyboardType: TextInputType.url,
            validator: _validateLinkedIn,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              _saving ? 'Enregistrement…' : 'Enregistrer les modifications',
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon profil professionnel'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.primaryDark,
      ),
      body: FutureBuilder<Coach>(
        future: _coachFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  snapshot.error.toString(),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final coach = snapshot.data;
          if (coach == null) {
            return const Center(
              child: Text('Impossible de charger votre fiche coach.'),
            );
          }
          _initializeControllers(coach);
          return _form(_coach!);
        },
      ),
    );
  }
}
