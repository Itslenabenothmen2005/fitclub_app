import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../models/abonnement.dart';
import '../../models/adherent.dart';
import '../../models/seance.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, this.isActive = true});

  final bool isActive;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  late final MobileScannerController _controller;
  bool _processing = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      autoStart: widget.isActive,
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.noDuplicates,
    );
  }

  @override
  void didUpdateWidget(covariant ScannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        unawaited(_startCamera());
      } else {
        unawaited(_stopCamera());
      }
    }
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _startCamera() async {
    try {
      await _controller.start();
      if (mounted) setState(() => _cameraError = null);
    } catch (error) {
      if (mounted) {
        setState(
          () => _cameraError = 'Impossible de démarrer la caméra : $error',
        );
      }
    }
  }

  Future<void> _stopCamera() async {
    try {
      await _controller.stop();
    } catch (error) {
      if (mounted) {
        setState(
          () => _cameraError = 'Impossible d’arrêter la caméra : $error',
        );
      }
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_processing) return;
    final uid = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .whereType<String>()
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    if (uid.isEmpty) return;
    unawaited(_handleScan(uid));
  }

  Future<void> _handleScan(String uid) async {
    _processing = true;
    try {
      await _controller.stop();
      final member = await _loadMember(uid);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _MemberDialog(
          member: member,
          onRegister: () => _registerEntry(member),
        ),
      );
    } catch (error) {
      if (mounted) _showMessage('Impossible de vérifier ce QR code : $error');
    } finally {
      _processing = false;
      if (mounted && widget.isActive) await _startCamera();
    }
  }

  Future<_ScannedMember> _loadMember(String uid) async {
    final memberSnapshot = await _db.collection('adherents').doc(uid).get();
    final memberData = memberSnapshot.data();
    if (!memberSnapshot.exists || memberData == null) {
      throw const FormatException('Aucun adhérent ne correspond à ce QR code.');
    }

    final member = Adherent.fromMap(memberSnapshot.id, memberData);
    Abonnement? plan;
    final planId = member.abonnementId;
    if (planId != null && planId.isNotEmpty) {
      final planSnapshot = await _db
          .collection('abonnements')
          .doc(planId)
          .get();
      final planData = planSnapshot.data();
      if (planSnapshot.exists && planData != null) {
        plan = Abonnement.fromMap(planSnapshot.id, planData);
      }
    }

    final today = _today;
    final start = member.dateDebutAbonnement;
    final end = plan == null || start == null
        ? null
        : DateTime(
            start.year,
            start.month + (member.dureeAbonnementMois ?? plan.dureeMois),
            start.day,
          );
    final subscriptionActive = end != null && !end.isBefore(today);
    final sessions = await _loadSessionsForToday(member, plan, today);
    final presenceSnapshot = await _presenceReference(member.id, today).get();

    return _ScannedMember(
      member: member,
      plan: plan,
      subscriptionEnd: end,
      subscriptionActive: subscriptionActive,
      sessions: sessions,
      alreadyPresent: presenceSnapshot.exists,
    );
  }

  Future<List<Seance>> _loadSessionsForToday(
    Adherent member,
    Abonnement? plan,
    DateTime today,
  ) async {
    final tomorrow = today.add(const Duration(days: 1));
    final sessionSnapshots = await _db
        .collection('seances')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
        .where('date', isLessThan: Timestamp.fromDate(tomorrow))
        .get();
    final todaySessions =
        sessionSnapshots.docs
            .map((document) => Seance.fromMap(document.id, document.data()))
            .toList()
          ..sort(
            (first, second) => first.dateHeure.compareTo(second.dateHeure),
          );

    final reservations = await _db
        .collection('reservations')
        .where('adherentId', isEqualTo: member.id)
        .get();
    final bookedSessionIds = reservations.docs
        .map((document) => document.data()['seanceId'])
        .whereType<String>()
        .toSet();
    final bookedToday = todaySessions
        .where((session) => bookedSessionIds.contains(session.id))
        .toList();
    if (bookedToday.isNotEmpty) return bookedToday;

    if (plan == null) return todaySessions;

    final day = _weekdayName(today.weekday).toLowerCase();
    final schedules = plan.horaires
        .where((schedule) => schedule.jour.toLowerCase() == day)
        .toList();
    if (schedules.isNotEmpty) {
      final scheduledToday = todaySessions.where((session) {
        final sessionMinutes = _minutesOfDay(session.heure);
        if (sessionMinutes == null) return false;
        return schedules.any((schedule) {
          final start = _minutesOfDay(schedule.heureDebut);
          final end = _minutesOfDay(schedule.heureFin);
          return start != null &&
              end != null &&
              sessionMinutes >= start &&
              sessionMinutes < end;
        });
      }).toList();
      if (scheduledToday.isNotEmpty) return scheduledToday;
    }

    final matchingType = todaySessions
        .where(
          (session) => session.type.toLowerCase() == plan.type.toLowerCase(),
        )
        .toList();
    return matchingType.isNotEmpty ? matchingType : todaySessions;
  }

  static DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String _weekdayName(int weekday) => const [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ][weekday - 1];

  static int? _minutesOfDay(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return null;
    }
    return hour * 60 + minute;
  }

  DocumentReference<Map<String, dynamic>> _presenceReference(
    String memberId,
    DateTime day,
  ) {
    final dateKey =
        '${day.year}'
        '${day.month.toString().padLeft(2, '0')}'
        '${day.day.toString().padLeft(2, '0')}';
    return _db.collection('presences').doc('${memberId}_$dateKey');
  }

  Future<void> _registerEntry(_ScannedMember scannedMember) async {
    final member = scannedMember.member;
    final today = _today;
    try {
      final recorded = await _db.runTransaction<bool>((transaction) async {
        final reference = _presenceReference(member.id, today);
        final existing = await transaction.get(reference);
        if (existing.exists) return false;
        transaction.set(reference, {
          'adherentId': member.id,
          'prenom': member.prenom,
          'nom': member.nom,
          'date': Timestamp.fromDate(today),
          'datePresence': FieldValue.serverTimestamp(),
          'seanceIds': scannedMember.sessions
              .map((session) => session.id)
              .toList(),
          'seances': scannedMember.sessions
              .map(
                (session) => {
                  'seanceId': session.id,
                  'type': session.type,
                  'heure': session.heure,
                },
              )
              .toList(),
          'validePar': FirebaseAuth.instance.currentUser?.uid,
        });
        return true;
      });

      if (!mounted) return;
      if (!recorded) {
        _showMessage('L’entrée de cet adhérent est déjà validée aujourd’hui.');
        return;
      }
      Navigator.of(context, rootNavigator: true).pop();
      _showMessage('Entrée validée pour ${member.nomComplet}.');
    } catch (error) {
      if (mounted) {
        _showMessage('Impossible d’enregistrer la présence : $error');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            onDetectError: (error, stackTrace) {
              if (mounted) {
                setState(
                  () => _cameraError = 'Erreur de lecture du QR code : $error',
                );
              }
            },
            errorBuilder: (context, error, child) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Caméra indisponible : $error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
          if (!widget.isActive)
            const ColoredBox(color: Color(0xFF111827))
          else
            Center(
              child: Container(
                width: 270,
                height: 270,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.primary, width: 4),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          if (widget.isActive)
            Positioned(
              left: 24,
              right: 24,
              bottom: 36,
              child: Column(
                children: [
                  Text(
                    _cameraError ?? 'Placez le QR code dans le cadre',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(blurRadius: 6, color: Colors.black)],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Le code sera vérifié dans la base des adhérents.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      shadows: [Shadow(blurRadius: 6, color: Colors.black)],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ScannedMember {
  const _ScannedMember({
    required this.member,
    required this.plan,
    required this.subscriptionEnd,
    required this.subscriptionActive,
    required this.sessions,
    required this.alreadyPresent,
  });

  final Adherent member;
  final Abonnement? plan;
  final DateTime? subscriptionEnd;
  final bool subscriptionActive;
  final List<Seance> sessions;
  final bool alreadyPresent;

  bool get canEnter => member.actif && subscriptionActive && !alreadyPresent;
}

class _MemberDialog extends StatelessWidget {
  const _MemberDialog({required this.member, required this.onRegister});

  final _ScannedMember member;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final subscriptionStatus = member.plan == null
        ? 'Aucun abonnement'
        : member.subscriptionActive
        ? 'Actif'
        : 'Expiré';
    final statusColor = member.subscriptionActive
        ? AppColors.accent
        : AppColors.error;

    return AlertDialog(
      title: const Text('Vérification de l’adhérent'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              member.member.nomComplet,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(member.member.email),
            const SizedBox(height: 20),
            _InfoRow(
              label: 'Abonnement',
              value: subscriptionStatus,
              valueColor: statusColor,
            ),
            if (member.plan != null)
              _InfoRow(label: 'Formule', value: member.plan!.type),
            if (member.subscriptionEnd != null)
              _InfoRow(
                label: 'Valable jusqu’au',
                value: Formatters.date(member.subscriptionEnd!),
              ),
            if (!member.member.actif)
              const _InfoRow(
                label: 'Compte',
                value: 'Désactivé',
                valueColor: AppColors.error,
              ),
            const SizedBox(height: 16),
            Text(
              'Séance(s) du jour',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            if (member.sessions.isEmpty)
              const Text('Aucune séance programmée aujourd’hui.')
            else
              for (final session in member.sessions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('${session.type} · ${session.heure}'),
                ),
            if (member.alreadyPresent) ...[
              const SizedBox(height: 12),
              const Text(
                'Entrée déjà validée aujourd’hui.',
                style: TextStyle(color: AppColors.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fermer'),
        ),
        FilledButton.icon(
          onPressed: member.canEnter ? onRegister : null,
          icon: const Icon(Icons.check),
          label: const Text('Valider l’entrée'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text('$label :')),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(color: valueColor, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
