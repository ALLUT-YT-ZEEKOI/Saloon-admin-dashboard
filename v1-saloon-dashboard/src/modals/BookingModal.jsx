import { useRef, useState } from 'react';
import Dialog from '../components/Dialog.jsx';
import Select from '../components/Select.jsx';
import Calendar from '../components/Calendar.jsx';
import ClientCombobox from '../components/ClientCombobox.jsx';
import Icon from '../components/Icon.jsx';
import { Field, SegTabs } from '../components/ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUI, useUIApi } from '../store/UIProvider.jsx';
import * as M from '../lib/mutations.js';
import { ACTIVE, CLOSE_MIN, OPEN_MIN, SLOT_STEP } from '../lib/constants.js';
import { slotLabel } from '../lib/queries.js';
import { addDays, fmtTime, mins, nowMin, plural, relDay, today, fmtDateShort } from '../lib/format.js';
import { serviceOptions, SvcInfo } from './shared.jsx';

const PERIODS = [
  { value: 'morning', label: 'Morning', from: 0, to: 12 * 60 },
  { value: 'afternoon', label: 'Afternoon', from: 12 * 60, to: 17 * 60 },
  { value: 'evening', label: 'Evening', from: 17 * 60, to: 24 * 60 },
];
const periodOf = (t) => PERIODS.find((p) => t >= p.from && t < p.to)?.value || 'morning';

export default function BookingModal({ clientId, date: preDate, staffId: preStaff, time: preTime }) {
  const { q, data, update } = useStore();
  const { route } = useUI();
  const ui = useUIApi();
  const saving = useRef(false);

  const [f, setF] = useState(() => {
    const T = today();
    const c = clientId ? q.clientBy(clientId) : null;
    let date = preDate && preDate >= T ? preDate : T;
    if (date === T && nowMin() >= CLOSE_MIN - 30) date = addDays(T, 1);
    const lastStaff = c ? q.clientStats(c).lastStaff : null;
    const onDutyFirst = q.team.find((s) => !q.isOff(s, date))?.id || q.team[0].id;
    return {
      name: c?.name || '', phone: c?.phone || '', service: '', date,
      time: preTime ?? null, timeAuto: preTime == null, period: null,
      staffId: preStaff || (lastStaff && !q.isOff(q.staffBy(lastStaff), date) ? lastStaff : onDutyFirst),
    };
  });
  const [errors, setErrors] = useState({});
  const set = (patch) => setF((x) => ({ ...x, ...patch }));

  const s = f.service ? q.svc(f.service) : null;
  const dur = s?.dur || 0;
  const st = q.staffBy(f.staffId);
  const open = s ? q.openSlots(f.staffId, f.date, dur) : [];
  const time = f.timeAuto ? (open[0] ?? null) : f.time;
  const match = q.findClientByName(f.name);
  const mst = match ? q.clientStats(match) : null;
  const staffOff = q.isOff(st, f.date);

  const periodCounts = Object.fromEntries(PERIODS.map((p) => [p.value, open.filter((t) => t >= p.from && t < p.to).length]));
  const period = f.period || (time != null ? periodOf(time) : PERIODS.find((p) => periodCounts[p.value])?.value || 'morning');
  const periodDef = PERIODS.find((p) => p.value === period);
  const chips = open.filter((t) => t >= periodDef.from && t < periodDef.to);

  // Every quarter hour of the working day, open or not — so any time can be checked.
  const allTimes = [];
  if (s) {
    const from = f.date === today() ? Math.max(OPEN_MIN, Math.ceil(nowMin() / SLOT_STEP) * SLOT_STEP) : OPEN_MIN;
    for (let t = from; t + dur <= CLOSE_MIN; t += SLOT_STEP) allTimes.push(t);
  }
  const openSet = new Set(open);
  const timeOptions = allTimes.map((t) => ({ value: t, label: fmtTime(t), meta: openSet.has(t) ? 'Open' : 'Busy', sub: undefined, group: PERIODS.find((p) => t >= p.from && t < p.to).label }));

  const useSlot = (x) => { set({ date: x.date, time: x.start, timeAuto: false, period: periodOf(x.start) }); setErrors((e) => ({ ...e, time: '' })); };

  let message = null;
  if (!s) {
    message = <p className="hint"><Icon name="info" />Choose a service to see open times.</p>;
  } else if (staffOff) {
    const nx = q.nextAvailable(f.staffId, addDays(f.date, 1), dur);
    message = (
      <div className="alert alert-warn"><Icon name="alert" /><div>
        <p><strong>{st.name} is off on {relDay(f.date)}.</strong></p>
        {nx && <p className="alert-act">Next available with {st.name}: <button type="button" className="btn btn-secondary btn-sm" data-action="bk-use" onClick={() => useSlot(nx)}>{slotLabel(nx)}</button></p>}
      </div></div>
    );
  } else if (!open.length) {
    const nx = q.nextAvailable(f.staffId, addDays(f.date, 1), dur);
    message = (
      <div className="alert alert-warn"><Icon name="alert" /><div>
        <p><strong>No open times left with {st.name} on {relDay(f.date)}.</strong></p>
        {nx && <p className="alert-act">Next available: <button type="button" className="btn btn-secondary btn-sm" data-action="bk-use" onClick={() => useSlot(nx)}>{slotLabel(nx)}</button></p>}
      </div></div>
    );
  } else if (time != null) {
    const chk = q.checkSlot(f.staffId, f.date, time, dur);
    if (chk.ok) {
      message = <p className="alert alert-ok"><Icon name="checkCircle" /><span>{st.name} is free {fmtTime(time)} – {fmtTime(time + dur)}.</span></p>;
    } else {
      const nx = q.nextAvailable(f.staffId, f.date, dur, chk.code === 'past' ? 0 : time);
      const others = chk.code === 'clash' ? q.team.filter((o) => o.id !== f.staffId && q.checkSlot(o.id, f.date, time, dur).ok) : [];
      message = (
        <div className="alert alert-warn"><Icon name="alert" /><div>
          <p><strong>That time is not available.</strong> {chk.text}</p>
          {nx && <p className="alert-act">Next available with {st.name}: <button type="button" className="btn btn-secondary btn-sm" data-action="bk-use" onClick={() => useSlot(nx)}>{slotLabel(nx)}</button></p>}
          {others.length > 0 && (
            <p className="alert-act">Free at {fmtTime(time)}: {others.map((o) => (
              <button key={o.id} type="button" className="btn btn-secondary btn-sm" data-action="bk-staff" onClick={() => set({ staffId: o.id })}>
                <span className="mini-dot" style={{ background: o.hue }} aria-hidden="true" />{o.name}
              </button>
            ))}</p>
          )}
        </div></div>
      );
    }
  }

  const submit = (e) => {
    e.preventDefault();
    if (saving.current) return;
    const errs = {};
    if (!f.name.trim()) errs.name = "Enter the client's name.";
    if (!f.service) errs.service = 'Choose a service.';
    if (f.service && time == null) errs.time = 'Choose a time.';
    if (!errs.time && f.service && !q.checkSlot(f.staffId, f.date, time, dur).ok) errs.time = 'Pick one of the open times.';
    setErrors(errs);
    const firstBad = errs.name ? 'bk-name' : errs.service ? 'bk-service' : errs.time ? 'bk-time' : null;
    if (firstBad) { document.getElementById(firstBad)?.focus(); return; }
    saving.current = true;
    const r = update((d, dq) => M.addBooking(d, dq, { name: f.name, phone: f.phone, serviceId: f.service, staffId: f.staffId, date: f.date, time }));
    if (route === 'appointments') ui.setPref('apptDate', f.date);
    ui.closeModal();
    ui.setFlash({ visit: r.visit.id });
    const bookedDate = f.date;
    ui.toast(`${r.client.name} booked · ${relDay(f.date)}, ${fmtTime(time)} with ${st.name}`, route === 'appointments' ? {} : {
      action: { label: 'View day', fn: () => { ui.setPref('apptDate', bookedDate); ui.navigate('appointments'); } },
    });
  };

  const marks = (k) => q.visitsOn(k).filter((v) => v.staffId === f.staffId && ACTIVE.includes(v.status)).length;

  const staffOptions = q.team.map((o) => ({
    value: o.id, label: o.name, sub: q.isOff(o, f.date) ? `Off on ${relDay(f.date)}` : o.role,
    avatar: { name: o.name, hue: o.hue, status: q.isOff(o, f.date) ? 'off' : undefined },
    meta: q.isOff(o, f.date) ? 'Off' : undefined,
  }));

  return (
    <Dialog
      title="Book appointment"
      subtitle="Pick a service, stylist and an open time"
      lead={<span className="dlg-badge tone-amber" aria-hidden="true"><Icon name="calPlus" /></span>}
      foot={(
        <div className="foot-split">
          <p className="foot-summary" aria-live="polite">
            {s && time != null
              ? <><Icon name="cal" /><span><strong>{relDay(f.date) === fmtDateShort(f.date) ? fmtDateShort(f.date) : `${relDay(f.date)}, ${fmtDateShort(f.date)}`}</strong> · {fmtTime(time)} – {fmtTime(time + dur)} · {st?.name}</span></>
              : <span className="muted">No time chosen yet</span>}
          </p>
          <div className="foot-row">
            <button type="button" className="btn btn-ghost" onClick={ui.closeModal}>Cancel</button>
            <button type="submit" form="bk-form" className="btn btn-primary btn-lg"><Icon name="check" />Book appointment</button>
          </div>
        </div>
      )}
    >
      <form id="bk-form" className="form bk-layout" noValidate onSubmit={submit}>
        <div className="bk-col">
          <p className="col-title">Client & service</p>
          <Field
            label="Client"
            htmlFor="bk-name"
            error={errors.name}
            hintId="bk-name-hint"
            hint={match
              ? <span className="hint-match"><Icon name="checkCircle" />Returning client · {plural(mst.visits, 'visit')}</span>
              : f.name.trim() ? 'New client — they will be added to Clients.' : 'Choose a saved client or type a new name.'}
          >
            <ClientCombobox
              id="bk-name"
              value={f.name}
              onChange={(v) => { const m = q.findClientByName(v); set({ name: v, ...(m && !f.phone ? { phone: m.phone } : {}) }); setErrors((x) => ({ ...x, name: '' })); }}
              onPick={(cl) => { set({ name: cl.name, phone: cl.phone }); setErrors((x) => ({ ...x, name: '' })); }}
              clients={data.clients}
              statsOf={q.clientStats}
              invalid={!!errors.name}
              describedBy={errors.name ? 'bk-name-err' : 'bk-name-hint'}
              autoFocus={!clientId}
            />
          </Field>
          <Field label="Phone" htmlFor="bk-phone" optional>
            <input id="bk-phone" className="input" type="tel" inputMode="tel" autoComplete="off" placeholder="98470 00000" value={f.phone} onChange={(e) => set({ phone: e.target.value })} />
          </Field>
          <Field label="Service" htmlFor="bk-service" labelId="bk-service-label" error={errors.service}>
            <Select
              id="bk-service"
              labelledBy="bk-service-label"
              value={f.service}
              onChange={(v) => { set({ service: v, timeAuto: f.timeAuto || f.time == null, period: null }); setErrors((x) => ({ ...x, service: '' })); }}
              options={serviceOptions(q.menu)}
              placeholder="Choose a service"
              searchable
              searchPlaceholder="Search services"
              invalid={!!errors.service}
              describedBy={errors.service ? 'bk-service-err' : undefined}
            />
            <SvcInfo s={s} />
          </Field>
          <Field label="Stylist" htmlFor="bk-staff" labelId="bk-staff-label">
            <Select
              id="bk-staff"
              labelledBy="bk-staff-label"
              value={f.staffId}
              onChange={(v) => set({ staffId: v, period: null })}
              options={staffOptions}
            />
          </Field>
        </div>

        <div className="bk-col bk-when">
          <p className="col-title">Date & time</p>
          <div className="field">
            <span className="label" id="bk-date-label">Date</span>
            <div className="cal-card" id="bk-date" data-value={f.date}>
              <Calendar value={f.date} min={today()} marks={marks} compact label="Appointment date" onChange={(k) => set({ date: k, period: null })} />
            </div>
          </div>
          <div className={`field ${errors.time ? 'has-error' : ''}`}>
            <div className="label-row">
              <span className="label" id="bk-slots-label">{s ? `Open times with ${st?.name} · ${relDay(f.date)}` : 'Open times'}</span>
              {s && open.length > 0 && <span className="label-meta">{plural(open.length, 'slot')} · {mins(dur)}</span>}
            </div>
            {s && open.length > 0 && (
              <>
                <SegTabs
                  size="sm"
                  label="Time of day"
                  value={period}
                  onChange={(v) => set({ period: v })}
                  options={PERIODS.map((p) => ({ value: p.value, label: p.label, count: periodCounts[p.value] }))}
                />
                <div className="slots" role="group" aria-labelledby="bk-slots-label">
                  {chips.length
                    ? chips.map((t) => (
                      <button key={t} type="button" className="slot num" data-time={t} aria-pressed={t === time} onClick={() => { set({ time: t, timeAuto: false }); setErrors((x) => ({ ...x, time: '' })); }}>
                        {fmtTime(t)}
                      </button>
                    ))
                    : <p className="hint">No open times in the {period}.</p>}
                </div>
              </>
            )}
            {s && (
              <div className="other-time">
                <span className="label-sm" id="bk-time-label">Or pick any time</span>
                <Select
                  id="bk-time"
                  size="sm"
                  labelledBy="bk-time-label"
                  value={time}
                  onChange={(v) => { set({ time: v, timeAuto: false, period: periodOf(v) }); setErrors((x) => ({ ...x, time: '' })); }}
                  options={timeOptions}
                  placeholder="Choose a time"
                  invalid={!!errors.time}
                  describedBy="bk-msg"
                  minWidth={220}
                />
              </div>
            )}
            {errors.time && <p className="error" id="bk-time-err" role="alert"><Icon name="alert" />{errors.time}</p>}
            <div id="bk-msg" className="slot-msg" aria-live="polite">{message}</div>
          </div>
        </div>
      </form>
    </Dialog>
  );
}
