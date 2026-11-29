
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import 'consulter_mes_seances_screen.dart';
import 'mes_adherents_screen.dart';
import 'mon_profil_coach_screen.dart';
import 'gerer_programmes_screen.dart';

// Dashboard du COACH
class CoachHomeScreen extends StatelessWidget {
  const CoachHomeScreen({super.key, required this.profile});

  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Menu latéral
      drawer: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                color: AppColors.primary,
              ),
              accountName: Text(
                'Coach ${profile?.prenom ?? ''}',
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              accountEmail: const Text(
                'Espace Coach',
                style: TextStyle(color: AppColors.primaryDark),
              ),
              currentAccountPicture: const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(
                  AppConfig.logoIcon,
                  color: AppColors.primaryDark,
                  size: 30,
                ),
              ),
            ),

            // Accueil
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Accueil'),
              onTap: () {
                Navigator.pop(context);
              },
            ),

            // Mes séances
            ListTile(
              leading: const Icon(Icons.event_note_outlined),
              title: const Text('Mes séances'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                    const ConsulterMesSeancesScreen(),
                  ),
                );
              },
            ),

            // Mes adhérents
            ListTile(
              leading: const Icon(Icons.people_outline),
              title: const Text('Mes adhérents'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MesAdherentsScreen(),
                  ),
                );
              },
            ),

            // Mon profil
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Mon profil'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MonProfilCoachScreen(),
                  ),
                );
              },
            ),

            const Spacer(),
            const Divider(),

            // Déconnexion
            ListTile(
              leading: const Icon(
                Icons.logout,
                color: Colors.red,
              ),
              title: const Text(
                'Déconnexion',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                AuthService().signOut();
              },
            ),

            const SizedBox(height: 15),
          ],
        ),
      ),

      appBar: AppBar(
        title: const Text('Espace Coach'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.primaryDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryDark,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Se déconnecter',
            onPressed: () => AuthService().signOut(),
          ),
        ],
      ),

      // الصفحة الرئيسية
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    AppConfig.logoIcon,
                    size: 32,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Bonjour Coach ${profile?.prenom ?? ''} !',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const Text(
                    'Bienvenue dans votre espace coach.',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Mes séances
            _card(
              Icons.event_note_outlined,
              'Mes séances',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                    const ConsulterMesSeancesScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // Mes adhérents
            _card(
              Icons.people_outline,
              'Mes adhérents',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MesAdherentsScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // Créer un programme d'entraînement
// Gérer les programmes
            _card(
              Icons.fitness_center,
              'Gérer les programmes',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const GererProgrammesScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Carte cliquable
  Widget _card(
      IconData icon,
      String title, {
        VoidCallback? onTap,
      }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.accent),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
