import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../store/salon_store.dart';
import '../sheets/billing_sheets.dart';
import 'common_widgets.dart';

Future<void> startVisitWithFeedback(
  BuildContext context,
  SalonStore store,
  Visit visit,
) async {
  final ok = await confirmAction(
    context,
    title: 'Start service?',
    message: '${store.clientName(visit)} · ${store.servicesText(visit.serviceIds)}',
    yes: 'Yes, start',
    no: 'Not now',
  );
  if (!ok || !context.mounted) return;
  final started = store.startService(visit.id);
  final message = started
      ? 'Service started for ${store.clientName(visit)}.'
      : visit.status == VisitStatus.waiting
      ? 'No space for the full service. ${store.clientName(visit)} is in the queue.'
      : 'This visit cannot be started now.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class VisitActions extends StatelessWidget {
  final SalonStore store;
  final Visit visit;
  final VoidCallback? onFinish;
  const VisitActions({
    super.key,
    required this.store,
    required this.visit,
    this.onFinish,
  });

  Future<void> extend(BuildContext context) async {
    final end = store.visitEnd(visit);
    final minutes = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Extend time', style: Theme.of(ctx).textTheme.titleLarge),
              Text('${store.clientName(visit)} · Ends at ${Fmt.time(end)}'),
              const SizedBox(height: 8),
              const Text(
                'Extra time keeps the price unchanged. Unavailable times conflict with bookings or closing time.',
              ),
              for (final n in [5, 10, 15, 20, 30, 45, 60])
                ListTile(
                  enabled: store.canExtendTime(visit, n),
                  title: Text('+ $n min'),
                  trailing: Text('Until ${Fmt.time(end + n)}'),
                  onTap: () => Navigator.pop(ctx, n),
                ),
            ],
          ),
        ),
      ),
    );
    if (minutes == null || !context.mounted) return;
    final ok =
        store.visitEnd(visit) == end && store.extendTime(visit.id, minutes);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Extended until ${Fmt.time(end + minutes)}.'
              : 'This time is no longer available.',
        ),
      ),
    );
  }

  Future<void> decline(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline this booking?'),
        content: Text(
          '${store.clientName(visit)} · ${Fmt.relDay(visit.dateKey)}, ${Fmt.time(visit.startMin)}. '
          'Call the customer to let them know.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Decline booking'),
          ),
        ],
      ),
    );
    if (ok == true) store.cancelVisit(visit.id);
  }

  @override
  Widget build(BuildContext context) {
    if (visit.isPending) {
      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        runSpacing: 4,
        children: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(90, 42)),
            onPressed: () => decline(context),
            child: const Text('Decline'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(90, 42)),
            onPressed: () => store.confirmBooking(visit.id),
            child: const Text('Confirm'),
          ),
        ],
      );
    }
    final booked = visit.status == VisitStatus.booked;
    final running = visit.status == VisitStatus.inService;
    if (!visit.isActive || (!running && visit.dateKey != Fmt.todayKey())) {
      return const SizedBox.shrink();
    }
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
    );
    const padding = EdgeInsets.symmetric(horizontal: 10);
    final primary = FilledButton(
      style: FilledButton.styleFrom(
        shape: shape,
        padding: padding,
        minimumSize: const Size(90, 42),
      ),
      onPressed: () {
        if (!running) {
          startVisitWithFeedback(context, store, visit);
          return;
        }
        if (onFinish != null) {
          onFinish!();
          return;
        }
        if (store.billingEnabled) {
          showFinishAndBillSheet(context, store, visit);
        } else {
          store.finishWithoutBill(visit);
        }
      },
      child: Text(
        running
            ? (store.billingEnabled ? 'Finish & bill' : 'Finish service')
            : booked
            ? 'Start service'
            : 'Start',
        textAlign: TextAlign.center,
      ),
    );
    if (!running && !booked) return primary;
    final secondary = OutlinedButton(
      style: OutlinedButton.styleFrom(
        shape: shape,
        padding: padding,
        minimumSize: const Size(90, 42),
      ),
      onPressed: () {
        if (running) {
          extend(context);
          return;
        }
        store.checkIn(visit.id);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '${store.clientName(visit)} checked in to the queue.',
              ),
            ),
          );
      },
      child: Text(
        running ? 'Extend time' : 'Check in',
        textAlign: TextAlign.center,
      ),
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 8,
      runSpacing: 4,
      children: [secondary, primary],
    );
  }
}
