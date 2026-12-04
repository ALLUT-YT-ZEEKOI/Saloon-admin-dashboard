import { ACTIVE, OPEN_MIN, CLOSE_MIN, SLOT_STEP, CLIENT_HUES } from './constants.js';
import {
  today, nowMin, addDays, dateKey, ceilTo, minsAgo, fmtTime, toHHMM, relDay, mins, money,
} from './format.js';

export const sumTotal = (bills) => bills.reduce((a, b) => a + b.total, 0);
export const byStart = (a, b) => a.start - b.start || (a.checkedInAt || 0) - (b.checkedInAt || 0);

export function shopStatus() {
  const n = nowMin();
  if (n < OPEN_MIN) return { open: false, text: `Closed · opens ${fmtTime(OPEN_MIN)}`, short: 'Closed' };
  if (n >= CLOSE_MIN) return { open: false, text: `Closed · opens ${fmtTime(OPEN_MIN)} tomorrow`, short: 'Closed' };
  return { open: true, text: `Open · closes ${fmtTime(CLOSE_MIN)}`, short: 'Open now' };
}

/** Earliest start >= from where [start, start+dur) touches none of the intervals. */
export function findGap(ivs, from, dur) {
  let t = from;
  const sorted = [...ivs].sort((a, b) => a.s - b.s);
  let moved = true;
  while (moved) {
    moved = false;
    for (const iv of sorted) {
      if (iv.s < t + dur && t < iv.e) { t = iv.e; moved = true; }
    }
  }
  return t;
}

export const clientHue = (name) => {
  let h = 0;
  for (const ch of String(name || '')) h = (h * 31 + ch.charCodeAt(0)) >>> 0;
  return CLIENT_HUES[h % CLIENT_HUES.length];
};

/** Every read of the salon data goes through these. `state` may be a live draft. */
export function makeQueries(state) {
  const svc = (id) => state.services.find((s) => s.id === id);
  const staffBy = (id) => state.staff.find((s) => s.id === id);
  const clientBy = (id) => state.clients.find((c) => c.id === id);
  const visitBy = (id) => state.visits.find((v) => v.id === id);
  const billBy = (id) => state.bills.find((b) => b.id === id);
  const durOfIds = (ids) => ids.reduce((a, id) => a + (svc(id)?.dur || 0), 0);
  const duration = (v) => durOfIds(v.services);
  const priceOf = (ids) => ids.reduce((a, id) => a + (svc(id)?.price || 0), 0);
  const servicesText = (ids) => ids.map((id) => svc(id)?.name || 'Service').join(' + ');
  const isOff = (s, date) => !!s && s.leave.includes(date);
  const visitsOn = (date) => state.visits.filter((v) => v.date === date);
  const clientName = (v) => clientBy(v.clientId)?.name || 'Client';
  const staffName = (id) => staffBy(id)?.name || '';
  const billOf = (v) => (v.billId ? billBy(v.billId) : null);
  const paidOn = (date) => state.bills.filter((b) => b.status === 'paid' && b.paidAt && dateKey(new Date(b.paidAt)) === date);
  const paidSince = (date) => state.bills.filter((b) => b.status === 'paid' && b.paidAt && dateKey(new Date(b.paidAt)) >= date);
  const unpaidBills = () => state.bills.filter((b) => b.status === 'unpaid').sort((a, b) => b.createdAt - a.createdAt);
  const waitingQueue = () => visitsOn(today()).filter((v) => v.status === 'waiting').sort((a, b) => a.checkedInAt - b.checkedInAt);
  const findClientByName = (name) => {
    const n = String(name || '').trim().toLowerCase();
    return n ? state.clients.find((c) => c.name.toLowerCase() === n) : null;
  };
  const visitEnd = (v) => (v.status === 'completed' ? (v.end ?? v.start + duration(v)) : v.start + duration(v));

  function clientStats(c) {
    const vs = state.visits.filter((v) => v.clientId === c.id);
    const done = vs.filter((v) => v.status === 'completed').sort((a, b) => (b.date + toHHMM(b.start)).localeCompare(a.date + toHHMM(a.start)));
    const bills = state.bills.filter((b) => b.clientId === c.id);
    const counts = {};
    done.forEach((v) => v.services.forEach((s) => { counts[s] = (counts[s] || 0) + 1; }));
    const fav = Object.entries(counts).sort((a, b) => b[1] - a[1])[0]?.[0] || null;
    return {
      all: vs,
      visits: done.length,
      last: done[0]?.date || null,
      lastStaff: done[0]?.staffId || null,
      fav,
      spent: sumTotal(bills.filter((b) => b.status === 'paid')),
      due: sumTotal(bills.filter((b) => b.status === 'unpaid')),
      upcoming: vs.filter((v) => ACTIVE.includes(v.status) && v.date >= today()).sort((a, b) => a.date.localeCompare(b.date) || a.start - b.start),
    };
  }

  /** Time a stylist is committed on a date: services done, in progress, booked, and queued walk-ins. */
  function busyIntervals(staffId, date, ignoreId) {
    const T = today(), n = nowMin();
    const mine = state.visits.filter((v) => v.staffId === staffId && v.date === date && v.id !== ignoreId);
    const out = [];
    for (const v of mine) {
      const d = duration(v);
      if (v.status === 'completed') out.push({ s: v.start, e: v.end ?? v.start + d, v });
      else if (v.status === 'in-service') out.push({ s: v.start, e: date === T ? Math.max(v.start + d, n + 5) : v.start + d, v });
      else if (v.status === 'booked') out.push({ s: v.start, e: v.start + d, v });
    }
    // Waiting clients assigned to this stylist hold the next gap, in queue order.
    mine.filter((v) => v.status === 'waiting')
      .sort((a, b) => (a.checkedInAt || 0) - (b.checkedInAt || 0))
      .forEach((v) => {
        const d = duration(v);
        const s = date !== T || v.start >= n ? v.start : findGap(out, n, d);
        out.push({ s, e: s + d, v, queued: true });
      });
    return out.sort((a, b) => a.s - b.s);
  }

  const freeAt = (staffId, dur) => findGap(busyIntervals(staffId, today()), nowMin(), dur);

  function checkSlot(staffId, date, start, dur, ignoreId) {
    const st = staffBy(staffId);
    if (!st) return { ok: false, code: 'staff', text: 'Choose a stylist.' };
    if (start == null || Number.isNaN(start)) return { ok: false, code: 'time', text: 'Choose a time.' };
    if (date < today()) return { ok: false, code: 'past', text: 'That date has already passed.' };
    if (date === today() && start < nowMin()) return { ok: false, code: 'past', text: 'That time has already passed today.' };
    if (start < OPEN_MIN || start + dur > CLOSE_MIN) {
      return { ok: false, code: 'hours', text: `Bookings run ${fmtTime(OPEN_MIN)} – ${fmtTime(CLOSE_MIN)}, and this ${mins(dur)} service has to finish by closing.` };
    }
    if (isOff(st, date)) return { ok: false, code: 'off', text: `${st.name} is off on ${relDay(date)}.` };
    const clash = busyIntervals(staffId, date, ignoreId).find((iv) => iv.s < start + dur && start < iv.e);
    if (clash) {
      const what = clash.v.status === 'waiting' ? 'a waiting client' : clash.v.status === 'in-service' ? 'a client in the chair' : 'a booking';
      return {
        ok: false, code: 'clash', clash,
        text: `${st.name} has ${what} ${fmtTime(clash.s)} – ${fmtTime(clash.e)} (${clientName(clash.v)}, ${servicesText(clash.v.services)}).`,
      };
    }
    return { ok: true };
  }

  function openSlots(staffId, date, dur) {
    const st = staffBy(staffId);
    if (!st || isOff(st, date) || date < today()) return [];
    const from = date === today() ? Math.max(OPEN_MIN, ceilTo(nowMin(), SLOT_STEP)) : OPEN_MIN;
    const ivs = busyIntervals(staffId, date);
    const out = [];
    for (let t = from; t + dur <= CLOSE_MIN; t += SLOT_STEP) {
      if (!ivs.some((iv) => iv.s < t + dur && t < iv.e)) out.push(t);
    }
    return out;
  }

  function nextAvailable(staffId, fromDate, dur, fromMin = 0) {
    const start = fromDate < today() ? today() : fromDate;
    for (let i = 0; i < 60; i++) {
      const day = addDays(start, i);
      const t = openSlots(staffId, day, dur).find((x) => i > 0 || x >= fromMin);
      if (t != null) return { date: day, start: t };
    }
    return null;
  }

  /** Live state of one stylist, for availability panels and pickers. */
  function staffNow(s) {
    const T = today(), n = nowMin();
    if (isOff(s, T)) return { state: 'off', label: 'Off today', short: 'Off', detail: 'Not working today' };
    const mine = visitsOn(T).filter((v) => v.staffId === s.id);
    const cur = mine.find((v) => v.status === 'in-service');
    const waiting = mine.filter((v) => v.status === 'waiting').sort((a, b) => a.checkedInAt - b.checkedInAt);
    const next = mine.filter((v) => v.status === 'booked' && v.start >= n - 10).sort(byStart)[0];
    if (cur) {
      const end = cur.start + duration(cur);
      const over = n > end;
      return {
        state: 'busy', visit: cur, until: Math.max(end, n),
        label: over ? 'Busy · finishing up' : `Busy until ${fmtTime(end)}`,
        short: over ? 'finishing up' : `till ${fmtTime(end)}`,
        detail: `With ${clientName(cur)} · ${servicesText(cur.services)}`,
      };
    }
    let detail = 'No more bookings today';
    if (waiting.length) detail = `${clientName(waiting[0])} is waiting`;
    else if (next) detail = `Next: ${clientName(next)} at ${fmtTime(next.start)}`;
    return { state: 'free', label: 'Available now', short: 'Free', detail, next, waiting };
  }

  /** Short status label for the badge, plus an optional detail line ("until 2:05 PM"). */
  function statusOf(v) {
    const T = today(), n = nowMin();
    const st = (cls, label, detail = '') => ({ cls, label, detail, text: detail ? `${label} · ${detail}` : label });
    switch (v.status) {
      case 'booked':
        if (v.date === T && n > v.start + 10) return st('late', 'Late', `${mins(n - v.start)} late`);
        if (v.date === T && v.start >= n && v.start - n <= 15) return st('booked', 'Booked', v.start === n ? 'due now' : `due in ${v.start - n} min`);
        return st('booked', 'Booked');
      case 'waiting': {
        const m = minsAgo(v.checkedInAt);
        return st('waiting', 'Waiting', m < 1 ? 'just arrived' : `${mins(m)} so far`);
      }
      case 'in-service': {
        const end = v.start + duration(v);
        if (v.date === T && n > end) return st('service', 'In service', `${mins(n - end)} over time`);
        return st('service', 'In service', `until ${fmtTime(end)}`);
      }
      case 'completed': {
        const b = billOf(v);
        if (b && b.status === 'unpaid') return st('unpaid', 'Payment due', money(b.total));
        return b ? st('done', 'Paid', `by ${b.method}`) : st('done', 'Completed');
      }
      case 'cancelled': return st('muted', 'Cancelled');
      case 'no-show': return st('muted', 'No-show');
      default: return st('muted', v.status);
    }
  }

  /** The one next step for a visit row. */
  function actionOf(v) {
    if (v.status === 'booked' && v.date === today()) return { act: 'checkin', label: 'Check in', tone: 'default' };
    if (v.status === 'waiting') return { act: 'start', label: 'Start service', tone: 'default' };
    if (v.status === 'in-service') return { act: 'finish', label: 'Finish & bill', tone: 'strong' };
    if (v.status === 'completed') {
      const b = billOf(v);
      if (b && b.status === 'unpaid') return { act: 'collect', label: 'Collect payment', tone: 'amber', id: b.id };
      if (b) return { act: 'receipt', label: 'Receipt', tone: 'quiet', id: b.id };
    }
    return null;
  }

  /** Booked + done minutes against the working day (0–1). */
  function staffLoad(staffId, date) {
    const used = state.visits
      .filter((v) => v.staffId === staffId && v.date === date && !['cancelled', 'no-show'].includes(v.status))
      .reduce((a, v) => a + Math.max(0, Math.min(CLOSE_MIN, visitEnd(v)) - Math.max(OPEN_MIN, v.start)), 0);
    return Math.min(1, used / (CLOSE_MIN - OPEN_MIN));
  }

  /** Active team and menu — removed staff and services stay in the data for history. */
  const team = state.staff.filter((s) => !s.archived);
  const menu = state.services.filter((s) => !s.archived);
  /** Bookings still to happen for a stylist (blocks removing them). */
  const openWork = (staffId) => state.visits.filter((v) => v.staffId === staffId && ACTIVE.includes(v.status) && v.date >= today());

  return {
    team, menu, openWork, state, svc, staffBy, clientBy, visitBy, billBy, duration, durOfIds, priceOf, servicesText, isOff, visitsOn,
    clientName, staffName, billOf, paidOn, paidSince, unpaidBills, waitingQueue, findClientByName, visitEnd,
    clientStats, busyIntervals, freeAt, checkSlot, openSlots, nextAvailable, staffNow, statusOf, actionOf, staffLoad,
  };
}

export const slotLabel = (x) => `${relDay(x.date)}, ${fmtTime(x.start)}`;
