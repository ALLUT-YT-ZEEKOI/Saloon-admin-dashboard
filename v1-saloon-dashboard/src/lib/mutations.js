/* Changes to the salon data. Each takes a draft copy (d) and queries over that draft (q). */
import { today, nowMin, uid, digits } from './format.js';

export function upsertClient(d, q, name, phone) {
  name = name.trim().replace(/\s+/g, ' ');
  phone = String(phone || '').trim();
  const pd = digits(phone);
  let c = pd.length >= 10 ? d.clients.find((x) => digits(x.phone).slice(-10) === pd.slice(-10)) : null;
  if (!c) c = q.findClientByName(name);
  if (!c) {
    c = { id: uid('c'), name, phone, note: '', createdAt: Date.now() };
    d.clients.push(c);
  } else if (phone && !c.phone) {
    c.phone = phone;
  }
  return c;
}

export function addWalkIn(d, q, { name, phone, serviceId, staffId }) {
  const client = upsertClient(d, q, name, phone);
  const dur = q.svc(serviceId).dur;
  const staffOk = staffId && !q.isOff(q.staffBy(staffId), today());
  const start = staffOk ? Math.max(nowMin(), q.freeAt(staffId, dur)) : nowMin();
  const v = {
    id: uid('v'), kind: 'walk-in', status: 'waiting', clientId: client.id, staffId: staffOk ? staffId : null,
    services: [serviceId], date: today(), start, checkedInAt: Date.now(), createdAt: Date.now(), note: '',
  };
  d.visits.push(v);
  const pos = q.waitingQueue().findIndex((x) => x.id === v.id) + 1;
  return { visit: v, client, pos };
}

export function addBooking(d, q, { name, phone, serviceId, staffId, date, time }) {
  const client = upsertClient(d, q, name, phone);
  const v = {
    id: uid('v'), kind: 'booking', status: 'booked', clientId: client.id, staffId,
    services: [serviceId], date, start: time, createdAt: Date.now(), note: '',
  };
  d.visits.push(v);
  return { visit: v, client };
}

export function checkIn(d, q, id) {
  const v = q.visitBy(id);
  if (!v || v.status !== 'booked') return null;
  v.status = 'waiting';
  v.checkedInAt = Date.now();
  return v;
}

export function startService(d, q, id, staffId) {
  const v = q.visitBy(id);
  if (!v || !['waiting', 'booked'].includes(v.status)) return null;
  v.status = 'in-service';
  v.staffId = staffId;
  v.start = nowMin();
  v.startedAt = Date.now();
  v.checkedInAt = v.checkedInAt || Date.now();
  return v;
}

/** One sale → one bill. If the visit already has a bill, nothing new is created. */
export function settleVisit(d, q, visitId, items, method) {
  const v = q.visitBy(visitId);
  if (!v) return null;
  if (v.billId) return { billId: v.billId, created: false };
  const ms = Date.now();
  v.services = [...items];
  v.status = 'completed';
  v.end = Math.max(v.start + 1, nowMin());
  v.finishedAt = ms;
  const b = {
    id: uid('b'), no: ++d.billSeq, visitId: v.id, clientId: v.clientId, staffId: v.staffId,
    items: items.map((id) => ({ serviceId: id, name: q.svc(id).name, price: q.svc(id).price })),
    total: q.priceOf(items), status: method ? 'paid' : 'unpaid', method: method || null, createdAt: ms, paidAt: method ? ms : null,
  };
  d.bills.push(b);
  v.billId = b.id;
  return { billId: b.id, created: true };
}

export function payBill(d, q, billId, method) {
  const b = q.billBy(billId);
  if (!b || b.status === 'paid') return null;
  b.status = 'paid';
  b.method = method;
  b.paidAt = Date.now();
  return b;
}

export function setVisitStatus(d, q, id, status) {
  const v = q.visitBy(id);
  if (!v) return null;
  v.status = status;
  if (status === 'cancelled') v.cancelledAt = Date.now();
  return v;
}

export function addClient(d, { name, phone, note }) {
  const c = { id: uid('c'), name: name.trim().replace(/\s+/g, ' '), phone: phone.trim(), note: note.trim(), createdAt: Date.now() };
  d.clients.push(c);
  return c;
}

export function updateClientNote(d, q, id, note) {
  const c = q.clientBy(id);
  if (c) c.note = note.trim();
  return c;
}

export function setDuty(d, q, id, onDuty) {
  const s = q.staffBy(id);
  const T = today();
  if (!s) return null;
  if (onDuty) s.leave = s.leave.filter((x) => x !== T);
  else if (!s.leave.includes(T)) s.leave.push(T);
  return s;
}

/* ------------------------------------------------------------------ team + menu management */
const tidy = (s) => String(s || '').trim().replace(/\s+/g, ' ');

export function addStaff(d, { name, role, phone, hue }) {
  const s = { id: uid('st'), name: tidy(name), role: tidy(role), phone: tidy(phone), hue, leave: [], createdAt: Date.now() };
  d.staff.push(s);
  return s;
}

export function updateStaff(d, q, id, { name, role, phone, hue }) {
  const s = q.staffBy(id);
  if (!s) return null;
  Object.assign(s, { name: tidy(name), role: tidy(role), phone: tidy(phone), hue });
  return s;
}

/** Removes a stylist from the team. Refused while they still have bookings to come. */
export function removeStaff(d, q, id) {
  const s = q.staffBy(id);
  if (!s) return { ok: false };
  const open = q.openWork(id).length;
  if (open) return { ok: false, open, name: s.name };
  if (q.team.length <= 1) return { ok: false, last: true, name: s.name };
  s.archived = true;
  s.archivedAt = Date.now();
  return { ok: true, name: s.name };
}

export function addService(d, { name, cat, dur, price }) {
  const s = { id: uid('s'), name: tidy(name), cat, dur: Number(dur), price: Math.round(Number(price)) };
  d.services.push(s);
  return s;
}

export function updateService(d, q, id, { name, cat, dur, price }) {
  const s = q.svc(id);
  if (!s) return null;
  Object.assign(s, { name: tidy(name), cat, dur: Number(dur), price: Math.round(Number(price)) });
  return s;
}

export function removeService(d, q, id) {
  const s = q.svc(id);
  if (!s) return { ok: false };
  if (q.menu.length <= 1) return { ok: false, last: true };
  s.archived = true;
  return { ok: true, name: s.name };
}

export function updateClient(d, q, id, { name, phone }) {
  const c = q.clientBy(id);
  if (!c) return null;
  c.name = tidy(name);
  c.phone = tidy(phone);
  return c;
}
