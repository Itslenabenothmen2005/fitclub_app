import 'package:flutter/material.dart';

import '../../data/admin_store.dart';
import '../../models/coach.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/admin/empty_state.dart';
import '../../widgets/admin/search_field.dart';

/// Écran ADHÉRENT : liste des coachs (lecture seule).
/// Pas de Scaffold ici : c'est AdherentShell qui fournit la barre verte.
class InfosCoachsScreen extends StatefulWidget {
  const InfosCoachsScreen({super.key});

  @override
  State<InfosCoachsScreen> createState() => _InfosCoachsScreenState();
}

class _InfosCoachsScreenState extends State<InfosCoachsScreen> {
  final _store = AdminStore.instance;
  String _query = '';

  List<Coach> _filtered() {
    final q = _query.trim().toLowerCase();
    final list = _store.coachs.where((c) {
      return q.isEmpty ||
          c.nomComplet.toLowerCase().contains(q) ||
          c.specialites.any((s) => s.toLowerCase().contains(q));
    }).toList();
    list.sort((a, b) => a.nomComplet.compareTo(b.nomComplet));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final items = _filtered();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: SearchField(
                hint: 'Rechercher un coach ou une spécialité',
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? EmptyState(
                      icon: Icons.sports_gymnastics,
                      message: _store.coachs.isEmpty
                          ? 'Aucun coach pour le moment.'
                          : 'Aucun coach ne correspond à votre recherche.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _CoachCard(
                        coach: items[i],
                        onTap: () => _showFiche(items[i]),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  void _showFiche(Coach c) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CoachFiche(coach: c),
    );
  }
}

/// Photo du coach, ou ses initiales si pas de photo / photo introuvable.
class _CoachPhoto extends StatelessWidget {
  const _CoachPhoto({required this.coach, this.radius = 28});

  final Coach coach;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initials = Formatters.initials(coach.prenom, coach.nom);
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withValues(alpha: 0.3),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: radius * 0.6,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryDark,
        ),
      ),
    );

    final url = coach.photoUrl?.trim();
    if (url == null || url.isEmpty) return ExcludeSemantics(child: fallback);

    return ExcludeSemantics(
      child: ClipOval(
        child: Image.network(
          url,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          loadingBuilder: (_, child, progress) =>
              progress == null ? child : fallback,
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }
}

/// Petite pastille de spécialité.
class _Chip extends StatelessWidget {
  const _Chip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }
}

class _CoachCard extends StatelessWidget {
  const _CoachCard({required this.coach, required this.onTap});

  final Coach coach;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nomComplet = coach.nomComplet.trim();
    final annees = coach.anneesExperience;
    final specialites = coach.specialites
        .map((specialite) => specialite.trim())
        .where((specialite) => specialite.isNotEmpty)
        .toList();

    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CoachPhoto(coach: coach),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (nomComplet.isNotEmpty)
                      Text(
                        nomComplet,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    if (annees != null)
                      Padding(
                        padding: EdgeInsets.only(
                          top: nomComplet.isNotEmpty ? 2 : 0,
                        ),
                        child: Text(
                          '${Formatters.plural(annees, 'an')} d\'expérience',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    if (specialites.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(
                          top: nomComplet.isNotEmpty || annees != null ? 8 : 0,
                        ),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final specialite in specialites)
                              _Chip(specialite),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fiche détaillée (bottom sheet).
class _CoachFiche extends StatelessWidget {
  const _CoachFiche({required this.coach});

  final Coach coach;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final nomComplet = coach.nomComplet.trim();
    final annees = coach.anneesExperience;
    final specialites = coach.specialites
        .map((specialite) => specialite.trim())
        .where((specialite) => specialite.isNotEmpty)
        .toList();

    Widget section(String titre, String texte, {bool selectable = false}) {
      final valeur = texte.trim();
      if (valeur.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titre, style: theme.bodySmall),
            const SizedBox(height: 2),
            if (selectable)
              SelectableText(valeur, style: theme.bodyLarge)
            else
              Text(valeur, style: theme.bodyLarge),
          ],
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: _CoachPhoto(coach: coach, radius: 48)),
            if (nomComplet.isNotEmpty) ...[
              const SizedBox(height: 12),
              Center(
                child: Text(
                  nomComplet,
                  style: theme.headlineMedium?.copyWith(fontSize: 22),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (specialites.isNotEmpty) ...[
              const SizedBox(height: 12),
              Center(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final specialite in specialites) _Chip(specialite),
                  ],
                ),
              ),
            ],
            if (annees != null)
              section('Expérience', Formatters.plural(annees, 'an')),
            section('À propos', coach.description),
            section('E-mail', coach.email, selectable: true),
            section('Téléphone', coach.telephone, selectable: true),
            section(
              'Expériences professionnelles',
              coach.experiencesProfessionnelles,
            ),
            section('Diplômes et certifications', coach.diplomesCertifications),
            section('LinkedIn', coach.linkedinUrl, selectable: true),
          ],
        ),
      ),
    );
  }
}
