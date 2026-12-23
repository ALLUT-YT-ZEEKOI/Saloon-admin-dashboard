import 'dart:convert';

import '../models/salon_models.dart';

/// The front desk records kept on the device: services, clients, visits, bills.
class DeskData {
  final List<ServiceItem> services;
  final List<Client> clients;
  final List<Visit> visits;
  final List<Bill> bills;
  final int billSeq;

  const DeskData(this.services, this.clients, this.visits, this.bills, this.billSeq);

  static int? _ms(DateTime? d) => d?.millisecondsSinceEpoch;
  static DateTime? _date(Object? ms) =>
      ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms as int);

  String encode() => jsonEncode({
    'billSeq': billSeq,
    'services': [
      for (final s in services)
        {
          'id': s.id,
          'name': s.name,
          'category': s.category,
          'duration': s.durationMin,
          'price': s.price,
          'offerPercent': s.offerPercent,
          'note': s.note,
          'offerValidUntil': s.offerValidUntil,
        },
    ],
    'clients': [
      for (final c in clients)
        {'id': c.id, 'name': c.name, 'phone': c.phone, 'note': c.note, 'createdAt': _ms(c.createdAt)},
    ],
    'visits': [
      for (final v in visits)
        {
          'id': v.id,
          'kind': v.kind.name,
          'clientId': v.clientId,
          'staffId': v.staffId,
          'date': v.dateKey,
          'start': v.startMin,
          'end': v.endMin,
          'services': v.serviceIds,
          'status': v.status.name,
          'note': v.note,
          'billId': v.billId,
          'confirmed': v.confirmed,
          'createdAt': _ms(v.createdAt),
          'checkedInAt': _ms(v.checkedInAt),
          'startedAt': _ms(v.startedAt),
          'finishedAt': _ms(v.finishedAt),
        },
    ],
    'bills': [
      for (final b in bills)
        {
          'id': b.id,
          'no': b.no,
          'visitId': b.visitId,
          'clientId': b.clientId,
          'staffId': b.staffId,
          'items': [
            for (final i in b.items) {'serviceId': i.serviceId, 'name': i.name, 'price': i.price},
          ],
          'total': b.total,
          'isPaid': b.isPaid,
          'method': b.method?.name,
          'createdAt': _ms(b.createdAt),
          'paidAt': _ms(b.paidAt),
        },
    ],
  });

  static DeskData decode(String source) {
    final data = jsonDecode(source) as Map<String, dynamic>;
    return DeskData(
      [
        for (final s in data['services'])
          ServiceItem(
            id: s['id'],
            name: s['name'],
            category: s['category'],
            durationMin: s['duration'],
            price: s['price'],
            offerPercent: s['offerPercent'],
            note: s['note'],
            offerValidUntil: s['offerValidUntil'],
          ),
      ],
      [
        for (final c in data['clients'])
          Client(
            id: c['id'],
            name: c['name'],
            phone: c['phone'],
            note: c['note'],
            createdAt: _date(c['createdAt'])!,
          ),
      ],
      [
        for (final v in data['visits'])
          Visit(
            id: v['id'],
            kind: VisitKind.values.byName(v['kind']),
            clientId: v['clientId'],
            staffId: v['staffId'],
            dateKey: v['date'],
            startMin: v['start'],
            endMin: v['end'],
            serviceIds: List<String>.from(v['services']),
            status: VisitStatus.values.byName(v['status']),
            note: v['note'],
            billId: v['billId'],
            confirmed: v['confirmed'],
            createdAt: _date(v['createdAt'])!,
            checkedInAt: _date(v['checkedInAt']),
            startedAt: _date(v['startedAt']),
            finishedAt: _date(v['finishedAt']),
          ),
      ],
      [
        for (final b in data['bills'])
          Bill(
            id: b['id'],
            no: b['no'],
            visitId: b['visitId'],
            clientId: b['clientId'],
            staffId: b['staffId'],
            items: [
              for (final i in b['items'])
                BillItem(serviceId: i['serviceId'], name: i['name'], price: i['price']),
            ],
            total: b['total'],
            isPaid: b['isPaid'],
            method: b['method'] == null ? null : PaymentMethod.values.byName(b['method']),
            createdAt: _date(b['createdAt'])!,
            paidAt: _date(b['paidAt']),
          ),
      ],
      data['billSeq'],
    );
  }
}
