import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../sheets/book_appointment_sheet.dart';
import '../sheets/walk_in_sheet.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/vee_logo.dart';

class AppDrawer extends StatelessWidget {
  final SalonStore store;
  final VoidCallback onOffers;
  final VoidCallback onOpenServices;
  final VoidCallback onOpenHowItWorks;
  final VoidCallback onOpenSettings;
  final VoidCallback onSignOut;

  const AppDrawer({
    super.key,
    required this.store,
    required this.onOffers,
    required this.onOpenServices,
    required this.onOpenHowItWorks,
    required this.onOpenSettings,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.darkBg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Brand header
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 14, 16),
              child: Row(
                children: [
                  const BrandBadge(size: 42, darkSurface: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'FindMyStyle',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          store.profile?.name ?? SalonInfo.shortName,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.darkMuted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppColors.darkMuted),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.darkLine),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                children: [
                  _DrawerSection('QUICK ACTIONS'),
                  _DrawerTile(
                    icon: Icons.person_add_alt_1_rounded,
                    label: 'Add walk-in',
                    accent: AppColors.goldLight,
                    onTap: () {
                      Navigator.pop(context);
                      showWalkInSheet(context, store);
                    },
                  ),
                  _DrawerTile(
                    icon: Icons.calendar_month_rounded,
                    label: 'Book appointment',
                    accent: AppColors.primaryLight,
                    onTap: () {
                      Navigator.pop(context);
                      showBookAppointmentSheet(context, store);
                    },
                  ),
                  const SizedBox(height: 12),
                  _DrawerSection('MANAGE & HELP'),
                  _DrawerTile(
                    icon: Icons.local_offer_outlined,
                    label: 'Offers & Promotions',
                    onTap: () {
                      Navigator.pop(context);
                      onOffers();
                    },
                  ),
                  _DrawerTile(
                    icon: Icons.sell_outlined,
                    label: 'Services & prices',
                    onTap: () {
                      Navigator.pop(context);
                      onOpenServices();
                    },
                  ),
                  _DrawerTile(
                    icon: Icons.help_outline_rounded,
                    label: 'How it works',
                    onTap: () {
                      Navigator.pop(context);
                      onOpenHowItWorks();
                    },
                  ),
                  _DrawerTile(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () {
                      Navigator.pop(context);
                      onOpenSettings();
                    },
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.darkLine),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.loggedInUser,
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          store.loggedInRole,
                          style: const TextStyle(color: AppColors.darkMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onSignOut();
                    },
                    style: TextButton.styleFrom(foregroundColor: const Color(0xFFFCA5A5)),
                    icon: const Icon(Icons.logout_rounded, size: 17),
                    label: const Text('Sign out', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerSection extends StatelessWidget {
  final String text;
  const _DrawerSection(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.darkMuted,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? accent;
  final VoidCallback onTap;

  const _DrawerTile({
    required this.icon,
    required this.label,
    this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(
        icon,
        size: 20,
        color: accent ?? AppColors.darkText,
      ),
      title: Text(
        label,
        style: const TextStyle(
          color: AppColors.darkText,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}
