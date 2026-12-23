import '../models/salon_profile.dart';
import 'registration_screen.dart';
import 'package:flutter/material.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'booking_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  final SalonStore store;
  final VoidCallback onSignOut;

  const SettingsScreen({
    super.key,
    required this.store,
    required this.onSignOut,
  });

  static const _title = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const _hint = TextStyle(
    fontSize: 12,
    height: 1.45,
    color: AppColors.muted,
  );

  Future<void> _save(BuildContext context, Future<bool> result) async {
    final saved = await result;
    if (!saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save this setting. It applies for this session only.',
          ),
        ),
      );
    }
  }

  Widget _icon(IconData icon, Color color) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, size: 21, color: color),
  );

  Widget _panel(List<Widget> rows) => Card(
    color: Colors.white,
    elevation: 0,
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.line),
    ),
    child: Column(
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0)
            const Divider(
              height: 1,
              indent: 64,
              endIndent: 16,
              color: AppColors.lineSoft,
            ),
          row,
        ],
      ],
    ),
  );

  Widget _label(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 0, 9),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 11,
        letterSpacing: 1.1,
        fontWeight: FontWeight.w800,
        color: AppColors.muted,
      ),
    ),
  );

  Widget _toggle({
    required String title,
    String? hint,
    required IconData icon,
    required Color color,
    required bool value,
    required ValueChanged<bool> change,
  }) => SwitchListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
    secondary: _icon(icon, color),
    title: Text(title, style: _title),
    subtitle: hint == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(hint, style: _hint),
          ),
    value: value,
    activeTrackColor: AppColors.primary,
    inactiveTrackColor: AppColors.line,
    inactiveThumbColor: Colors.white,
    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    onChanged: change,
  );

  Widget _profile(BuildContext context) {
    final staff = store.staffManagementEnabled;
    final open = store.isSalonOpen;
    final capacity = store.rules.forDate(Fmt.todayKey());
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xff733460)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 6, 5, 18),
            child: Row(
              children: [
                PersonAvatar(
                  name: store.loggedInUser,
                  size: 48,
                  color: const Color(0xff885477),
                  ring: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.loggedInUser,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        store.loggedInRole,
                        style: _hint.copyWith(color: AppColors.darkMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 8,
                          color: open
                              ? const Color(0xff83edbd)
                              : AppColors.goldLight,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          open ? 'Open' : 'Closed',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              leading: _icon(Icons.calendar_month_outlined, AppColors.primary),
              title: Text(
                staff ? 'Opening hours' : 'Booking settings',
                style: _title,
              ),
              subtitle: Text(
                [
                  '${Fmt.time(store.opening)} – ${Fmt.time(store.closing)}',
                  if (!staff)
                    'Today · $capacity ${capacity == 1 ? "guest" : "guests"} at once',
                ].join('\n'),
                style: _hint,
              ),
              trailing: staff
                  ? null
                  : const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.primary,
                    ),
              onTap: staff
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BookingSettingsScreen(store: store),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (ctx, _) => Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _profile(ctx),
                const SizedBox(height: 12),
                _panel([
                  ListTile(
                    leading: _icon(Icons.storefront_outlined, AppColors.primary),
                    title: Text(store.profile?.name ?? 'Register your salon', style: _title),
                    subtitle: Text(store.profile == null ? 'Add your business and contact details' :
                        '${store.profile!.type} ? ${store.profile!.city}', style: _hint),
                    trailing: const Icon(Icons.edit_outlined, size: 20),
                    onTap: () => Navigator.push(ctx, MaterialPageRoute<SalonProfile>(
                      builder: (_) => RegistrationScreen(store: store),
                    )),
                  ),
                ]),
                _label('PERMISSIONS'),
                _panel([
                  _toggle(
                    title: 'Staff Management',
                    hint: store.staffManagementEnabled
                        ? 'Assign staff and manage shifts.'
                        : 'One calendar, no staff assignments.',
                    icon: Icons.groups_outlined,
                    color: const Color(0xff724391),
                    value: store.staffManagementEnabled,
                    change: (v) => _save(ctx, store.setStaffManagement(v)),
                  ),
                  _toggle(
                    title: 'Billing',
                    hint: store.billingEnabled
                        ? 'Collect payments and issue receipts.'
                        : 'Finish services without a bill.',
                    icon: Icons.receipt_long_outlined,
                    color: const Color(0xff187566),
                    value: store.billingEnabled,
                    change: (v) => _save(ctx, store.setBilling(v)),
                  ),
                ]),
                _label('APP PREFERENCES'),
                _panel([
                  _toggle(
                    title: 'Visit guide',
                    hint: 'Show visit steps on Today.',
                    icon: Icons.route_outlined,
                    color: const Color(0xff3b689b),
                    value: store.showGuideOnHome,
                    change: store.setShowGuide,
                  ),
                  _toggle(
                    title: 'Walk-in alert sound',
                    icon: Icons.notifications_active_outlined,
                    color: const Color(0xffa65c28),
                    value: store.notifyWalkIns,
                    change: store.setNotifyWalkIns,
                  ),
                  if (store.billingEnabled)
                    _toggle(
                      title: 'Show GST on receipts',
                      icon: Icons.percent_rounded,
                      color: AppColors.teal,
                      value: store.showGstOnReceipt,
                      change: store.setShowGstOnReceipt,
                    ),
                ]),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.line),
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onSignOut();
                  },
                  icon: const Icon(Icons.logout_rounded, size: 19),
                  label: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
