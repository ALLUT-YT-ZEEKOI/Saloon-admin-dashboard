import 'fixture_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vee_one_salon/sheets/detail_sheets.dart';
import 'package:vee_one_salon/store/salon_store.dart';
import 'package:vee_one_salon/models/salon_models.dart';
import 'package:vee_one_salon/widgets/staff_hours.dart';

void main() {
  test('Monthly totals count each worked day once and preserve minutes', () {
    final store = fixtureStore();
    final member = store.staff.first;
    store.recordHours(member, '2026-01-01', const WorkShift(end: 1115));
    store.setExtraOvertime(member, '2026-01-01', 40);
    store.setExtraOvertime(member, '2026-01-01', 45);
    store.setExtraOvertime(member, '2026-01-02', 15);
    store.recordHours(member, '2026-01-03', const WorkShift(end: 1070));
    store.setExtraOvertime(member, '2026-02-01', 120);
    final report = member.reportFor('2026-01');
    expect(report.days.length, 3);
    expect(report.overtimeDays, 2);
    expect(report.regular, 950);
    expect(report.overtime, 95);
    expect(hm(report.total), '17h 25m');
    store.setExtraOvertime(member, '2026-01-02', 0);
    expect(member.reportFor('2026-01').days.length, 2);
    expect(() => store.setExtraOvertime(member, '2026-01-01', 1000),
        throwsArgumentError);
  });

  testWidgets('Add overtime from team report', (tester) async {
    final store = fixtureStore();
    await tester.pumpWidget(MaterialApp(home: TeamHoursScreen(store: store)));
    await tester.tap(find.text(store.staff.first.name));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add overtime'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '1');
    await tester.enterText(find.byType(TextFormField).last, '35');
    await tester.pumpAndSettle();
    expect(find.textContaining('Daily OT: 1h 35m'), findsOneWidget);
    await tester.tap(find.text('Save overtime'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Days worked: 1 · OT days: 1'), findsOneWidget);
    expect(store.staff.first.workedOn(Fmt.todayKey()).total, 95);
  });

  test('Breaks, daily overtime and corrections', () {
    final store = fixtureStore();
    final member = store.staff.first;
    final day = Fmt.todayKey();
    store.recordHours(member, day, const WorkShift(end: 1170));
    expect(member.workLog[day]!.worked, 570);
    expect(member.workLog[day]!.overtime, 90);
    store.recordHours(member, day, const WorkShift());
    expect(member.workLog[day]!.overtime, 0);
    expect(const WorkShift(end: 540).valid, isFalse);
    store.recordHours(member, day, null);
    expect(member.workLog, isEmpty);
  });

  testWidgets('Staff roles and services survive add and edit', (tester) async {
    final store = fixtureStore();
    final initial = store.staff.length;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showStaffFormSheet(
                context,
                store,
                existing: store.staff.length == initial
                    ? null
                    : store.staff.last,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(String text) async {
      final target = find.text(text).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Open');
    expect(find.text('Add photo'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Maya');
    await tester.enterText(find.byType(TextField).at(1), '9876543210');
    await tap('Hair stylist');
    await tap('Barber');
    await tap('Select tasks');
    await tap('Haircut (Men)');
    await tap('Haircut (Women)');
    await tap('Done');
    await tap('Daily shift & overtime');
    await tap('Apply');
    await tap('Add to team');
    expect(store.staff.last.shift!.worked, 480);
    expect(store.staff.last.workLog, isEmpty);
    expect(store.staff.last.roles, {'Hair stylist', 'Barber'});
    expect(store.staff.last.phone, '9876543210');
    final data = await rootBundle.load('assets/brand/findmystyle_icon.png');
    store.staff.last.photo = data.buffer.asUint8List();
    expect(store.staff.last.taskIds, {'s-hcm', 's-hcw'});
    await tap('Open');
    expect(find.text('Change photo'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove photo'));
    await tester.pumpAndSettle();
    expect(find.text('Add photo'), findsOneWidget);
    expect(find.text('Tasks (2)'), findsOneWidget);
    await tap('Barber');
    await tap('Add role');
    await tester.enterText(find.byType(TextFormField).last, '  barber ');
    await tap('Save role');
    expect(find.text('This role already exists'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'Spa therapist');
    await tap('Save role');
    await tester.tap(find.byTooltip('Edit Hair stylist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Hair expert');
    await tap('Save role');
    expect(store.staffById('st-rah')!.roles, {'Hair expert'});
    await tap('Save changes');
    expect(store.staff.last.shift!.worked, 480);
    expect(store.staff.last.photo, isNull);
    expect(store.staff.last.roles, {'Hair expert', 'Spa therapist'});
    expect(store.staffRoles, contains('Spa therapist'));
    expect(store.staff.last.taskIds, {'s-hcm', 's-hcw'});
  });
}
