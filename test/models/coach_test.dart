import 'package:flutter_test/flutter_test.dart';

import 'package:fitclub/models/coach.dart';

void main() {
  group('Coach', () {
    test('reads and writes professional profile fields', () {
      final coach = Coach.fromMap('coach-1', {
        'ownerUid': 'user-1',
        'prenom': 'Camille',
        'nom': 'Martin',
        'email': 'camille@example.com',
        'telephone': '0600000000',
        'specialites': ['Fitness', 'Musculation'],
        'description': 'Accompagnement personnalisé.',
        'photoUrl': 'https://example.com/coach.jpg',
        'anneesExperience': 8,
        'experiencesProfessionnelles': 'Coach en salle depuis 2018.',
        'diplomesCertifications': 'BPJEPS AF',
        'linkedinUrl': 'https://www.linkedin.com/in/camille-martin',
      });

      expect(coach.id, 'coach-1');
      expect(coach.ownerUid, 'user-1');
      expect(coach.nomComplet, 'Camille Martin');
      expect(coach.anneesExperience, 8);
      expect(coach.toMap()['photoUrl'], 'https://example.com/coach.jpg');
      expect(
        coach.toMap()['experiencesProfessionnelles'],
        'Coach en salle depuis 2018.',
      );
    });

    test('supports existing coach documents without profile fields', () {
      final coach = Coach.fromMap('coach-legacy', {
        'prenom': 'Alex',
        'nom': 'Durand',
        'specialites': ['Yoga'],
      });

      expect(coach.ownerUid, isNull);
      expect(coach.photoUrl, isNull);
      expect(coach.anneesExperience, isNull);
      expect(coach.experiencesProfessionnelles, isEmpty);
      expect(coach.diplomesCertifications, isEmpty);
      expect(coach.linkedinUrl, isEmpty);
    });
  });
}
