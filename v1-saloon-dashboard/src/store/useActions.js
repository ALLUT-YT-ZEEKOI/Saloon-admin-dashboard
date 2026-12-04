import { useMemo } from 'react';
import { useStore } from './StoreProvider.jsx';
import { useUIApi } from './UIProvider.jsx';
import { makeQueries, sumTotal } from '../lib/queries.js';
import * as M from '../lib/mutations.js';
import { fmtTime, today, plural, money } from '../lib/format.js';

/** Every front-desk action, in one place. Stable across renders. */
export function useActions() {
  const { update, get, reset } = useStore();
  const ui = useUIApi();

  return useMemo(() => {
    const Q = () => makeQueries(get());

    const A = {
      walkIn: (pre = {}) => ui.openModal('walkin', pre, { root: !pre.keepStack }),
      book: (pre = {}) => ui.openModal('booking', pre, { root: !pre.keepStack }),
      openVisit: (id) => ui.openModal('visit', { id }),
      openClient: (id, opts) => ui.openModal('client', { id }, opts),
      addClient: (pre = {}) => ui.openModal('addClient', pre),
      staffForm: (id) => ui.openModal('staffForm', { id }, { root: true }),
      serviceForm: (id) => ui.openModal('serviceForm', { id }, { root: true }),
      receipt: (billId, opts = {}) => ui.openModal('receipt', { billId, confirm: !!opts.confirm }, opts),
      collect: (billId, opts = {}) => {
        const b = Q().billBy(billId);
        if (!b) return;
        if (b.status === 'paid') return A.receipt(billId, opts);
        ui.openModal('payment', { billId }, opts);
      },
      finish: (visitId) => {
        const q = Q();
        const v = q.visitBy(visitId);
        if (!v) return;
        const b = q.billOf(v);
        if (b) return b.status === 'paid' ? A.receipt(b.id) : A.collect(b.id);
        if (v.status === 'in-service') ui.openModal('checkout', { visitId });
      },

      checkIn: (id) => {
        let note = '';
        const v = update((d, q) => {
          const live = M.checkIn(d, q, id);
          if (live?.staffId) {
            const sn = q.staffNow(q.staffBy(live.staffId));
            note = sn.state === 'free' ? ` · ${q.staffName(live.staffId)} is free now` : ` · ${q.staffName(live.staffId)} is ${sn.label.toLowerCase()}`;
          }
          return live && { name: q.clientName(live) };
        });
        if (!v) return;
        ui.closeModal();
        ui.setFlash({ visit: id });
        ui.toast(`${v.name} checked in${note}`);
      },

      start: (id) => {
        const q = Q();
        const v = q.visitBy(id);
        if (!v || !['waiting', 'booked'].includes(v.status) || v.date !== today()) return;
        if (v.staffId) {
          const st = q.staffBy(v.staffId);
          const sn = q.staffNow(st);
          if (sn.state === 'free') return A.startWith(id, v.staffId);
          return ui.openModal('chooser', { id, note: `${st.name} is ${sn.state === 'off' ? 'off today' : sn.label.toLowerCase()}. Choose another stylist, or wait.` });
        }
        ui.openModal('chooser', { id });
      },

      startWith: (id, staffId) => {
        const q = Q();
        const st = q.staffBy(staffId);
        if (q.staffNow(st).state !== 'free') { ui.toast(`${st.name} is not free right now`, { tone: 'warn' }); return; }
        const r = update((d, dq) => {
          const v = M.startService(d, dq, id, staffId);
          return v && { name: dq.clientName(v), end: v.start + dq.duration(v) };
        });
        if (!r) return;
        ui.closeModal();
        ui.setFlash({ visit: id });
        ui.toast(`${r.name} is with ${st.name} · until ${fmtTime(r.end)}`);
      },

      /** Returns the bill id; a second call for the same visit returns the same bill. */
      settle: (visitId, items, method) => {
        const r = update((d, q) => M.settleVisit(d, q, visitId, items, method));
        if (!r) return null;
        if (r.created) ui.setFlash(method ? { visit: visitId, stat: 'collected' } : { visit: visitId });
        ui.clearToasts();
        ui.openModal('receipt', { billId: r.billId, confirm: true }, { replace: true });
        return r.billId;
      },

      pay: (billId, method) => {
        const b = update((d, q) => M.payBill(d, q, billId, method));
        if (b) ui.setFlash({ stat: 'collected', visit: b.visitId });
        ui.clearToasts();
        ui.openModal('receipt', { billId, confirm: true }, { replace: true });
      },

      cancelVisit: (id) => {
        const r = update((d, q) => { const v = M.setVisitStatus(d, q, id, 'cancelled'); return v && { name: q.clientName(v), kind: v.kind }; });
        ui.closeModal();
        if (r) ui.toast(`${r.name} — ${r.kind === 'walk-in' ? 'removed from the queue' : 'appointment cancelled'}`);
      },
      noShow: (id) => {
        const r = update((d, q) => { const v = M.setVisitStatus(d, q, id, 'no-show'); return v && q.clientName(v); });
        ui.closeModal();
        if (r) ui.toast(`${r} marked as no-show`);
      },

      toggleDuty: (id) => {
        const q = Q();
        const s = q.staffBy(id);
        const T = today();
        if (!q.isOff(s, T)) {
          const mine = q.visitsOn(T).filter((v) => v.staffId === id);
          if (mine.some((v) => v.status === 'in-service')) { ui.toast(`${s.name} has a client in the chair — finish that service first`, { tone: 'warn' }); return; }
          const open = mine.filter((v) => ['booked', 'waiting'].includes(v.status)).length;
          update((d, dq) => M.setDuty(d, dq, id, false));
          ui.toast(open ? `${s.name} is off today · ${plural(open, 'booking')} need another stylist` : `${s.name} marked off for today`, { tone: open ? 'warn' : 'ok' });
        } else {
          update((d, dq) => M.setDuty(d, dq, id, true));
          ui.toast(`${s.name} is on duty`);
        }
      },

      confirmReset: () => ui.openModal('confirm', {
        title: 'Reset demo data?',
        body: 'Appointments, bills and clients go back to a fresh demo day around the current time.',
        confirmLabel: 'Reset demo data',
        tone: 'danger',
        onConfirm: 'reset',
      }, { root: true }),
      reset: () => {
        reset();
        ui.resetPrefs();
        ui.closeModal();
        ui.toast('Demo data reset for today');
      },

      /** Runs the next action of a visit row (see queries.actionOf). */
      run: (a, visitId) => {
        if (!a) return;
        const id = a.id || visitId;
        ({ checkin: A.checkIn, start: A.start, finish: A.finish, collect: A.collect, receipt: A.receipt })[a.act]?.(id);
      },

      collectedSummary: () => {
        const q = Q();
        return `Collected today: ${money(sumTotal(q.paidOn(today())))}`;
      },
    };
    return A;
  }, [update, get, reset, ui]);
}
