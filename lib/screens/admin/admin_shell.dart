import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/adherent/adherent_action.dart';
import '../../widgets/admin/admin_app_bar.dart';
import 'coaches_screen.dart';
import 'dashboard_screen.dart';
import 'members_screen.dart';
import 'scanner_screen.dart';
import 'sessions_screen.dart';
import 'subscriptions_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  static const _items = [
    AdherentAction('Tableau de bord', Icons.dashboard_outlined),
    AdherentAction('Adhérents', Icons.people_outline),
    AdherentAction('Coachs', Icons.sports_gymnastics),
    AdherentAction('Séances', Icons.event_available_outlined),
    AdherentAction('Abonnements', Icons.card_membership_outlined),
    AdherentAction('Scanner Présences', Icons.qr_code_scanner),
  ];

  void _select(int i) {
    setState(() => _index = i);
    Navigator.of(context).pop();
  }

  void _logout() {
    AuthService().signOut();
  }

  Widget _drawerHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 24,
        20,
        20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(bottomRight: Radius.circular(32)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            child: Icon(
              AppConfig.logoIcon,
              size: 32,
              color: AppColors.primaryDark,
            ),
          ),
          SizedBox(height: 12),
          Text(
            AppConfig.appName,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
            ),
          ),
          Text(
            'Espace Administrateur',
            style: TextStyle(fontSize: 16, color: AppColors.primaryDark),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: adminAppBar(_items[_index].label),
      drawer: Drawer(
        child: Column(
          children: [
            _drawerHeader(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: ListTile(
                        leading: Icon(_items[i].icon),
                        title: Text(
                          _items[i].label,
                          style: const TextStyle(fontSize: 16),
                        ),
                        selected: i == _index,
                        selectedColor: AppColors.primaryDark,
                        selectedTileColor: AppColors.primary.withValues(
                          alpha: 0.25,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onTap: () => _select(i),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.error),
                  title: const Text(
                    'Se déconnecter',
                    style: TextStyle(fontSize: 16, color: AppColors.error),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: _logout,
                ),
              ),
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _index,
        children: [
          const DashboardScreen(),
          const MembersScreen(),
          const CoachesScreen(),
          const SessionsScreen(),
          const SubscriptionsScreen(),
          ScannerScreen(isActive: _index == 5),
        ],
      ),
    );
  }
}
