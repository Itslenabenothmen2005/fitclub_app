import 'package:flutter/material.dart';

/// Une action de l'adhérent : un nom, une icône et une description facultative.
/// (Utilisée par le menu du shell ET par les cartes du tableau de bord.)
class AdherentAction {
  const AdherentAction(this.label, this.icon, {this.description});

  final String label;
  final IconData icon;
  final String? description;
}