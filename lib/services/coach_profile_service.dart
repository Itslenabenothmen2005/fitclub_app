import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/coach.dart';

class CoachProfileFailure implements Exception {
  const CoachProfileFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class CoachProfileService {
  CoachProfileService({FirebaseFirestore? firestore, FirebaseStorage? storage})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  Future<Coach> loadForAccount({
    required String uid,
    required String email,
    required bool emailVerified,
  }) async {
    final owned = await _firestore
        .collection('coachs')
        .where('ownerUid', isEqualTo: uid)
        .limit(2)
        .get();
    if (owned.docs.length > 1) {
      throw const CoachProfileFailure(
        'Plusieurs fiches coach sont associées à ce compte. Contactez un administrateur.',
      );
    }
    if (owned.docs.isNotEmpty) {
      return Coach.fromMap(owned.docs.first.id, owned.docs.first.data());
    }

    if (email.trim().isEmpty) {
      throw const CoachProfileFailure(
        'Aucune fiche coach n’est associée à cette adresse e-mail.',
      );
    }
    if (!emailVerified) {
      throw const CoachProfileFailure(
        'Vérifiez votre adresse e-mail puis reconnectez-vous pour associer votre fiche coach.',
      );
    }

    final matches = await _firestore
        .collection('coachs')
        .where('email', isEqualTo: email.trim())
        .limit(2)
        .get();
    if (matches.docs.isEmpty) {
      throw const CoachProfileFailure(
        'Aucune fiche coach ne correspond à votre compte. Contactez un administrateur pour associer votre fiche.',
      );
    }
    if (matches.docs.length > 1) {
      throw const CoachProfileFailure(
        'Plusieurs fiches coach utilisent cette adresse e-mail. Contactez un administrateur.',
      );
    }

    final coachRef = matches.docs.single.reference;
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(coachRef);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw const CoachProfileFailure(
          'La fiche coach associée n’existe plus.',
        );
      }

      final ownerUid = data['ownerUid'] as String?;
      if (ownerUid != null && ownerUid != uid) {
        throw const CoachProfileFailure(
          'Cette fiche coach est déjà associée à un autre compte.',
        );
      }
      if ((data['email'] as String? ?? '').trim() != email.trim()) {
        throw const CoachProfileFailure(
          'L’adresse e-mail de la fiche coach a changé. Contactez un administrateur.',
        );
      }

      transaction.set(coachRef, {'ownerUid': uid}, SetOptions(merge: true));
    });

    final linked = await coachRef.get();
    final data = linked.data();
    if (data == null) {
      throw const CoachProfileFailure(
        'Impossible de relire la fiche coach après son association.',
      );
    }
    return Coach.fromMap(linked.id, data);
  }

  Future<Coach> saveProfessionalInfo({
    required Coach coach,
    required String ownerUid,
    required List<String> specialites,
    required String description,
    required int? anneesExperience,
    required String experiencesProfessionnelles,
    required String diplomesCertifications,
    required String linkedinUrl,
    Uint8List? photoBytes,
    String? photoContentType,
  }) async {
    if (coach.ownerUid != ownerUid) {
      throw const CoachProfileFailure(
        'Vous ne pouvez modifier que votre propre profil professionnel.',
      );
    }

    var photoUrl = coach.photoUrl;
    if (photoBytes != null) {
      final reference = _storage.ref().child('coachs/${coach.id}/profile');
      await reference.putData(
        photoBytes,
        SettableMetadata(contentType: photoContentType ?? 'image/jpeg'),
      );
      photoUrl = await reference.getDownloadURL();
    }

    final updates = <String, dynamic>{
      'ownerUid': ownerUid,
      'specialites': specialites,
      'description': description,
      'photoUrl': photoUrl,
      'anneesExperience': anneesExperience,
      'experiencesProfessionnelles': experiencesProfessionnelles,
      'diplomesCertifications': diplomesCertifications,
      'linkedinUrl': linkedinUrl,
    };
    final coachRef = _firestore.collection('coachs').doc(coach.id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(coachRef);
      if (!snapshot.exists || snapshot.data()?['ownerUid'] != ownerUid) {
        throw const CoachProfileFailure(
          'Vous ne pouvez modifier que votre propre profil professionnel.',
        );
      }
      transaction.update(coachRef, updates);
    });

    return Coach.fromMap(coach.id, {...coach.toMap(), ...updates});
  }
}
