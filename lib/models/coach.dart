/// Un coach de la salle de sport.
class Coach {
  final String id;
  final String? ownerUid;
  final String prenom;
  final String nom;
  final String email;
  final String telephone;
  final List<String> specialites;
  final String description;
  final String? photoUrl;
  final int? anneesExperience;
  final String experiencesProfessionnelles;
  final String diplomesCertifications;
  final String linkedinUrl;

  const Coach({
    required this.id,
    required this.prenom,
    required this.nom,
    required this.email,
    required this.telephone,
    required this.specialites,
    required this.description,
    this.ownerUid,
    this.photoUrl,
    this.anneesExperience,
    this.experiencesProfessionnelles = '',
    this.diplomesCertifications = '',
    this.linkedinUrl = '',
  });

  String get nomComplet => '$prenom $nom';

  /// Document Firestore -> objet Coach.
  /// L'id n'est pas dans les données : c'est le nom du document.
  /// Chaque champ a une valeur de secours ('' ou []) pour ne jamais planter.
  factory Coach.fromMap(String id, Map<String, dynamic> d) => Coach(
    id: id,
    ownerUid: d['ownerUid'] as String?,
    prenom: d['prenom'] as String? ?? '',
    nom: d['nom'] as String? ?? '',
    email: d['email'] as String? ?? '',
    telephone: d['telephone'] as String? ?? '',
    // Firestore renvoie une liste "dynamic" : on la convertit en List<String>.
    specialites: List<String>.from(d['specialites'] ?? []),
    description: d['description'] as String? ?? '',
    photoUrl: d['photoUrl'] as String?,
    anneesExperience: (d['anneesExperience'] as num?)?.toInt(),
    experiencesProfessionnelles:
        d['experiencesProfessionnelles'] as String? ?? '',
    diplomesCertifications: d['diplomesCertifications'] as String? ?? '',
    linkedinUrl: d['linkedinUrl'] as String? ?? '',
  );

  /// Objet Coach -> données à enregistrer dans Firestore (sans l'id).
  Map<String, dynamic> toMap() => {
    'ownerUid': ownerUid,
    'prenom': prenom,
    'nom': nom,
    'email': email,
    'telephone': telephone,
    'specialites': specialites,
    'description': description,
    'photoUrl': photoUrl,
    'anneesExperience': anneesExperience,
    'experiencesProfessionnelles': experiencesProfessionnelles,
    'diplomesCertifications': diplomesCertifications,
    'linkedinUrl': linkedinUrl,
  };
}
