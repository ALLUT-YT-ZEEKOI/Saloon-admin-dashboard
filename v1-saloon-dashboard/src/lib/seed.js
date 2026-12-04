import { DATA_VERSION, SERVICE_CATALOG, SLOT_STEP, STAFF_HUES } from './constants.js';
import { today, nowMin, atMs, addDays, ceilTo, uid } from './format.js';

/** A believable working day, built around the current time so the demo always looks live. */
export function seed() {
  const T = today();
  const N = Math.floor(nowMin() / 5) * 5;
  const durOf = (ids) => ids.reduce((a, id) => a + SERVICE_CATALOG.find((s) => s.id === id).dur, 0);
  const fitsToday = (start, ids) => start >= 0 && start + durOf(ids) <= 24 * 60 - 1;

  const st = {
    version: DATA_VERSION,
    services: SERVICE_CATALOG.map((s) => ({ ...s })),
    staff: [
      { id: 'st-raj', name: 'Rajesh', role: 'Senior stylist', leave: [] },
      { id: 'st-anj', name: 'Anjali', role: 'Beautician', leave: [] },
      { id: 'st-rah', name: 'Rahul', role: 'Hair stylist', leave: [] },
      { id: 'st-sne', name: 'Sneha', role: 'Hair & skin specialist', leave: [] },
      { id: 'st-aru', name: 'Arun', role: 'Barber', leave: [T] },
    ].map((s) => ({ ...s, hue: STAFF_HUES[s.id] })),
    clients: [],
    visits: [],
    bills: [],
    billSeq: 1000,
  };

  const people = [
    ['c-meera', 'Meera Nair', '98470 21543', -420, 'Prefers Sneha. Sensitive scalp — use mild products.'],
    ['c-arjun', 'Arjun Pillai', '94471 30982', -380, ''],
    ['c-lakshmi', 'Lakshmi Menon', '90379 44120', -300, 'Monthly facial. Likes the 10:30 AM slot.'],
    ['c-fathima', 'Fathima S.', '81297 65034', 0, ''],
    ['c-akhil', 'Akhil Kumar', '96339 18276', -200, ''],
    ['c-divya', 'Divya Rajan', '97456 02318', -150, ''],
    ['c-sanjay', 'Sanjay Varma', '94950 77641', -120, ''],
    ['c-anu', 'Anu Thomas', '99610 45389', -250, 'Colour formula: 5.3 golden brown.'],
    ['c-gopika', 'Gopika R.', '70127 93650', -60, ''],
    ['c-nikhil', 'Nikhil Das', '80861 22795', -90, ''],
    ['c-reshma', 'Reshma B.', '95442 61807', -180, ''],
    ['c-hari', 'Hari Krishnan', '94464 38150', -220, 'Usually settles his bill at the end of the week.'],
    ['c-joseph', 'Joseph Mathew', '98950 47213', 0, ''],
  ];
  st.clients = people.map(([id, name, phone, since, note]) => ({
    id, name, phone, note, createdAt: since === 0 ? atMs(T, Math.max(0, N - 180)) : atMs(addDays(T, since), 10 * 60),
  }));

  const addVisit = (o) => {
    const v = { id: uid('v'), kind: 'booking', status: 'booked', staffId: null, services: [], note: '', ...o };
    if (!v.createdAt) v.createdAt = atMs(addDays(v.date, -2), 12 * 60);
    st.visits.push(v);
    return v;
  };
  const addBill = (v, method, ms, unpaid) => {
    const items = v.services.map((id) => { const s = SERVICE_CATALOG.find((x) => x.id === id); return { serviceId: id, name: s.name, price: s.price }; });
    const b = {
      id: uid('b'), no: 0, visitId: v.id, clientId: v.clientId, staffId: v.staffId, items,
      total: items.reduce((a, i) => a + i.price, 0),
      status: unpaid ? 'unpaid' : 'paid', method: unpaid ? null : method, createdAt: ms, paidAt: unpaid ? null : ms,
    };
    st.bills.push(b);
    v.billId = b.id;
  };
  const addDone = (o, method, unpaid = false) => {
    const d = durOf(o.services);
    const v = addVisit({
      ...o, status: 'completed', end: o.start + d,
      checkedInAt: atMs(o.date, o.start - 6), startedAt: atMs(o.date, o.start), finishedAt: atMs(o.date, o.start + d),
    });
    addBill(v, method, atMs(o.date, o.start + d + 2), unpaid);
  };

  // Past visits — give each client a history
  [
    ['c-meera', -49, 11 * 60, ['s-hcw', 's-spa'], 'st-sne', 'UPI'],
    ['c-meera', -21, 16 * 60 + 30, ['s-spa'], 'st-sne', 'UPI'],
    ['c-lakshmi', -28, 10 * 60 + 30, ['s-gfa'], 'st-anj', 'Cash'],
    ['c-anu', -35, 12 * 60, ['s-col'], 'st-sne', 'UPI'],
    ['c-akhil', -20, 18 * 60 + 30, ['s-hcm'], 'st-rah', 'UPI'],
    ['c-arjun', -14, 18 * 60, ['s-hcm', 's-brd'], 'st-raj', 'UPI'],
    ['c-hari', -12, 10 * 60, ['s-hcm', 's-brd'], 'st-raj', 'Cash'],
    ['c-divya', -10, 15 * 60, ['s-ffa'], 'st-anj', 'Card'],
    ['c-sanjay', -7, 17 * 60 + 15, ['s-hcm'], 'st-aru', 'Cash'],
    ['c-gopika', -3, 13 * 60, ['s-thr', 's-cln'], 'st-anj', 'Cash'],
    ['c-reshma', -1, 11 * 60 + 45, ['s-ped'], 'st-sne', 'Card'],
    ['c-lakshmi', -1, 16 * 60, ['s-mas'], 'st-raj', 'Cash'],
    ['c-nikhil', -1, 19 * 60, ['s-hcm'], 'st-rah', 'UPI'],
  ].forEach(([clientId, d, start, services, staffId, method]) =>
    addDone({ clientId, date: addDays(T, d), start, services, staffId }, method));

  // Today — finished earlier
  if (fitsToday(N - 170, ['s-hcm', 's-brd'])) addDone({ clientId: 'c-joseph', kind: 'walk-in', date: T, start: N - 170, services: ['s-hcm', 's-brd'], staffId: 'st-raj', createdAt: atMs(T, N - 176) }, 'Cash');
  if (fitsToday(N - 150, ['s-cln'])) addDone({ clientId: 'c-lakshmi', date: T, start: N - 150, services: ['s-cln'], staffId: 'st-anj' }, 'UPI');
  if (fitsToday(N - 110, ['s-hcm', 's-mas'])) addDone({ clientId: 'c-hari', kind: 'walk-in', date: T, start: N - 110, services: ['s-hcm', 's-mas'], staffId: 'st-rah', createdAt: atMs(T, N - 116) }, null, true);

  // Today — in the chair right now
  addVisit({ clientId: 'c-meera', date: T, start: N - 25, services: ['s-spa'], staffId: 'st-sne', status: 'in-service', checkedInAt: atMs(T, N - 32), startedAt: atMs(T, N - 25) });
  addVisit({ clientId: 'c-akhil', kind: 'walk-in', date: T, start: N - 10, services: ['s-hcm'], staffId: 'st-rah', status: 'in-service', checkedInAt: atMs(T, N - 14), startedAt: atMs(T, N - 10), createdAt: atMs(T, N - 14) });

  // Today — waiting at the counter
  addVisit({ clientId: 'c-divya', date: T, start: N - 5, services: ['s-hcw'], staffId: 'st-anj', status: 'waiting', checkedInAt: atMs(T, N - 9) });
  addVisit({ clientId: 'c-fathima', kind: 'walk-in', date: T, start: N - 6, services: ['s-thr'], staffId: null, status: 'waiting', checkedInAt: atMs(T, N - 6), createdAt: atMs(T, N - 6) });

  // Today — still to come
  [
    ['c-sanjay', 25, ['s-hcm', 's-brd'], 'st-raj'],
    ['c-nikhil', 40, ['s-hcm'], 'st-rah'],
    ['c-anu', 50, ['s-col'], 'st-sne'],
    ['c-gopika', 75, ['s-ffa'], 'st-anj'],
    ['c-arjun', 120, ['s-hcm'], 'st-raj'],
    ['c-reshma', 165, ['s-man'], 'st-sne'],
  ].forEach(([clientId, off, services, staffId]) => {
    const start = ceilTo(N + off, SLOT_STEP);
    if (fitsToday(start, services)) addVisit({ clientId, date: T, start, services, staffId });
  });

  // Coming days
  const TM = addDays(T, 1), D2 = addDays(T, 2);
  [
    [TM, 'c-lakshmi', 10 * 60 + 30, ['s-gfa'], 'st-anj'],
    [TM, 'c-arjun', 10 * 60, ['s-hcm', 's-brd'], 'st-raj'],
    [TM, 'c-meera', 11 * 60, ['s-hcw'], 'st-sne'],
    [TM, 'c-akhil', 12 * 60 + 30, ['s-hcm'], 'st-rah'],
    [TM, 'c-divya', 16 * 60, ['s-ped'], 'st-sne'],
    [TM, 'c-hari', 17 * 60 + 30, ['s-hcm'], 'st-aru'],
    [TM, 'c-reshma', 18 * 60, ['s-spa'], 'st-anj'],
    [D2, 'c-anu', 11 * 60, ['s-ker'], 'st-sne'],
    [D2, 'c-gopika', 15 * 60, ['s-thr', 's-ffa'], 'st-anj'],
  ].forEach(([date, clientId, start, services, staffId]) => addVisit({ clientId, date, start, services, staffId }));

  // Receipt numbers follow the order bills were raised
  st.bills.sort((a, b) => a.createdAt - b.createdAt).forEach((b) => { b.no = ++st.billSeq; });
  return st;
}
