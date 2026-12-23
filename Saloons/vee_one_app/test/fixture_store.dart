import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vee_one_salon/models/salon_models.dart';
import 'package:vee_one_salon/store/salon_store.dart';

SalonStore fixtureStore({SharedPreferences? preferences}) {
  final store = SalonStore(preferences: preferences);
  final cut = ServiceItem(
    id: 's-hcm',
    name: 'Haircut (Men)',
    category: 'Hair',
    price: 200,
    durationMin: 30,
  );
  final beard = ServiceItem(
    id: 's-brd',
    name: 'Beard',
    category: 'Hair',
    price: 120,
    durationMin: 20,
  );
  store.services.addAll([
    cut,
    ServiceItem(
      id: 's-hcw',
      name: 'Haircut (Women)',
      category: 'Hair',
      price: 450,
      durationMin: 45,
    ),
    beard,
  ]);
  store.staff.addAll([
    StaffMember(
      id: 'st-rah',
      name: 'Rahul',
      roles: {'Hair stylist'},
      hue: Colors.blue,
    ),
    StaffMember(
      id: 'st-sne',
      name: 'Sneha',
      roles: {'Beautician'},
      hue: Colors.pink,
    ),
  ]);
  final today = Fmt.todayKey(), end = Fmt.addDays(today, 30);
  store.offers.create([cut], 1, 'Cut', 169, today, end, '');
  store.offers.create([cut, beard], 1, 'Combo', 269, today, end, '');
  store.offers.create([cut], 3, 'Group', 499, today, end, '');
  final client = store.addClient(name: 'Test client', phone: '');
  store.addClient(name: 'Another client', phone: '');
  for (final status in [
    VisitStatus.completed,
    VisitStatus.inService,
    VisitStatus.booked,
  ]) {
    store.visits.add(
      Visit(
        id: 'test-${status.name}',
        clientId: client.id,
        dateKey: today,
        startMin: 600,
        endMin: 630,
        serviceIds: [cut.id],
        staffId: 'st-sne',
        createdAt: DateTime.now(),
        kind: status == VisitStatus.booked
            ? VisitKind.online
            : VisitKind.booking,
        status: status,
      ),
    );
  }
  return store;
}
