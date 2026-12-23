import 'feedback_screen.dart';
import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../sheets/detail_sheets.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/common_widgets.dart';
import '../widgets/vee_logo.dart';
import 'appointments_screen.dart';
import 'billing_screen.dart';
import 'clients_screen.dart';
import 'how_it_works_screen.dart';
import 'services_screen.dart';
import 'offers_screen.dart';
import 'offer_editor.dart';
import '../sheets/book_appointment_sheet.dart';
import 'settings_screen.dart';
import 'staff_screen.dart';
import 'today_screen.dart';
import 'online_screen.dart';

class MainShell extends StatefulWidget {
  final SalonStore store;
  final VoidCallback onSignOut;

  const MainShell({
    super.key,
    required this.store,
    required this.onSignOut,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  void _openServices() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ServicesScreen(store: widget.store),
      ),
    );
  }

  void _openHowItWorks() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HowItWorksScreen(store: widget.store),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          store: widget.store,
          onSignOut: widget.onSignOut,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final unpaidCount = store.unpaidBills().length;

        final newOnline = store.pendingOnline().length;

        final tabs = [0, 1, 5, 2, if (store.staffManagementEnabled) 3, if (store.billingEnabled) 4];
        final activeTab = tabs.contains(_tab) ? _tab : 0;
        final screens = [
          TodayScreen(
            store: store,
            onNavigateTab: (i) => setState(() => _tab = i),
            onOpenHowItWorks: _openHowItWorks,
          ),
          AppointmentsScreen(store: store),
          ClientsScreen(store: store),
          if (store.staffManagementEnabled)
            StaffScreen(store: store, onOpenServices: _openServices)
          else
            const SizedBox.shrink(),
          if (store.billingEnabled) BillingScreen(store: store) else const SizedBox.shrink(),
          OnlineScreen(store: store),
        ];

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                const BrandBadge(size: 34, darkSurface: true),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FindMyStyle',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                      Text(
                        store.profile?.name ?? SalonInfo.shortName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: AppColors.darkMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                OpenStatusPill(isOpen: store.isSalonOpen),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Services & prices',
                onPressed: _openServices,
                icon: const Icon(Icons.sell_outlined, size: 20),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: IconButton.filled(
                  tooltip: 'Add new',
                  onPressed: () => showQuickAddSheet(
                    context,
                    store,
                    () => setState(() => _tab = 4),
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.goldLight,
                    foregroundColor: AppColors.darkBg,
                    minimumSize: const Size(36, 36),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 22),
                ),
              ),
            ],
          ),
          drawer: AppDrawer(
            store: store,
            onOffers: () => Navigator.push(context, MaterialPageRoute(
              builder: (page) => OffersScreen(
                store: store,
                feedback: FeedbackScreen(store: store),
                book: (id) => showBookAppointmentSheet(page, store, offerId: id),
                edit: (offer) => Navigator.push(page, MaterialPageRoute(
                  builder: (_) => OfferEditor(store: store, existing: offer),
                )),
              ),
            )),
            onOpenServices: _openServices,
            onOpenHowItWorks: _openHowItWorks,
            onOpenSettings: _openSettings,
            onSignOut: widget.onSignOut,
          ),
          body: IndexedStack(
            index: activeTab,
            children: screens,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tabs.indexOf(activeTab),
            onDestinationSelected: (i) => setState(() => _tab = tabs[i]),
            backgroundColor: Colors.white,
            indicatorColor: AppColors.primarySoft,
            surfaceTintColor: Colors.transparent,
            elevation: 6,
            shadowColor: Colors.black12,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
                label: 'Today',
              ),
              const NavigationDestination(
                icon: Icon(Icons.event_note_outlined),
                selectedIcon: Icon(Icons.event_note_rounded, color: AppColors.primary),
                label: 'Bookings',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: newOnline > 0,
                  label: Text('$newOnline'),
                  child: const Icon(Icons.language_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: newOnline > 0,
                  label: Text('$newOnline'),
                  child: const Icon(Icons.language_rounded, color: AppColors.primary),
                ),
                label: 'Online',
              ),
              const NavigationDestination(
                icon: Icon(Icons.people_outline_rounded),
                selectedIcon: Icon(Icons.people_rounded, color: AppColors.primary),
                label: 'Clients',
              ),
              if (store.staffManagementEnabled)
                const NavigationDestination(
                  icon: Icon(Icons.content_cut_outlined),
                  selectedIcon: Icon(Icons.content_cut_rounded, color: AppColors.primary),
                  label: 'Staff',
                ),
              if (store.billingEnabled)
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: unpaidCount > 0,
                    label: Text('$unpaidCount'),
                    child: const Icon(Icons.receipt_long_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: unpaidCount > 0,
                    label: Text('$unpaidCount'),
                    child: const Icon(Icons.receipt_long_rounded, color: AppColors.primary),
                  ),
                  label: 'Billing',
                ),
            ],
          ),
        );
      },
    );
  }
}
