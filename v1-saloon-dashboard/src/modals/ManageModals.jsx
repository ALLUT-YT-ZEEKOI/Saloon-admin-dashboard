import { useEffect, useRef, useState } from 'react';
import Dialog from '../components/Dialog.jsx';
import Select from '../components/Select.jsx';
import Icon from '../components/Icon.jsx';
import { Avatar, Field } from '../components/ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUIApi } from '../store/UIProvider.jsx';
import * as M from '../lib/mutations.js';
import { ROLE_PRESETS, SERVICE_CATEGORIES, STAFF_PALETTE } from '../lib/constants.js';
import { digits, mins, money, plural, relDay } from '../lib/format.js';

const COLOUR_NAMES = ['Blue', 'Rose', 'Teal', 'Violet', 'Amber', 'Sky', 'Rust', 'Green', 'Plum', 'Slate'];
const DURATIONS = [10, 15, 20, 30, 40, 45, 60, 75, 90, 120, 150, 180, 240];

/** "Tap again to confirm" for destructive buttons; resets after 4 seconds. */
function useTwoTap() {
  const [armed, setArmed] = useState(false);
  const timer = useRef(0);
  useEffect(() => () => clearTimeout(timer.current), []);
  return [armed, (fn) => {
    if (armed) { clearTimeout(timer.current); setArmed(false); fn(); return; }
    setArmed(true);
    clearTimeout(timer.current);
    timer.current = setTimeout(() => setArmed(false), 4000);
  }];
}

/* ------------------------------------------------------------------ Add / edit staff */
export function StaffFormModal({ id }) {
  const { q, update } = useStore();
  const ui = useUIApi();
  const s = id ? q.staffBy(id) : null;
  const [f, setF] = useState(() => {
    const used = new Set(q.team.map((x) => x.hue));
    return { name: s?.name || '', role: s?.role || '', phone: s?.phone || '', hue: s?.hue || STAFF_PALETTE.find((h) => !used.has(h)) || STAFF_PALETTE[0] };
  });
  const [errors, setErrors] = useState({});
  const [removeMsg, setRemoveMsg] = useState('');
  const [armed, twoTap] = useTwoTap();
  const set = (patch) => { setF((x) => ({ ...x, ...patch })); setErrors((e) => ({ ...e, ...Object.fromEntries(Object.keys(patch).map((k) => [k, ''])) })); };

  if (id && !s) return null;
  const open = s ? q.openWork(s.id).length : 0;

  const submit = (e) => {
    e.preventDefault();
    const errs = {};
    const name = f.name.trim();
    if (!name) errs.name = 'Enter their name.';
    else if (q.team.some((x) => x.id !== id && x.name.toLowerCase() === name.toLowerCase())) errs.name = `There is already a staff member called ${name}. Add a surname or initial.`;
    if (!f.role.trim()) errs.role = 'Enter their role, or tap one of the suggestions.';
    const pd = digits(f.phone);
    if (pd && pd.length < 10) errs.phone = 'Enter a 10-digit mobile number, or leave it blank.';
    setErrors(errs);
    const bad = ['name', 'role', 'phone'].find((k) => errs[k]);
    if (bad) { document.getElementById(`sf-${bad}`)?.focus(); return; }
    if (s) {
      update((d, dq) => M.updateStaff(d, dq, s.id, f));
      ui.closeModal();
      ui.toast(`${name}'s details saved`);
    } else {
      update((d) => M.addStaff(d, f));
      ui.closeModal();
      ui.toast(`${name} added to the team · on duty today`);
    }
  };

  const remove = () => twoTap(() => {
    const r = update((d, dq) => M.removeStaff(d, dq, s.id));
    if (r.ok) { ui.closeModal(); ui.toast(`${r.name} removed from the team · past visits and bills are kept`); return; }
    if (r.last) setRemoveMsg('Keep at least one staff member on the team.');
    else setRemoveMsg(`${r.name} still has ${plural(r.open, 'booking')} to come. Cancel them or book them with someone else first.`);
  });

  return (
    <Dialog
      title={s ? 'Edit staff member' : 'Add staff member'}
      subtitle={s ? `${s.name} · ${s.role}` : 'They can take walk-ins and bookings straight away'}
      lead={<span className="dlg-badge tone-navy" aria-hidden="true"><Icon name={s ? 'edit' : 'userPlus'} /></span>}
      foot={(
        <div className="foot-split">
          {s ? (
            <button type="button" className={`btn ${armed ? 'btn-danger' : 'btn-ghost danger-text'}`} data-action="remove-staff" onClick={remove}>
              <Icon name="trash" />{armed ? 'Tap again to remove' : 'Remove from team'}
            </button>
          ) : <span />}
          <div className="foot-row">
            <button type="button" className="btn btn-ghost" onClick={ui.closeModal}>Cancel</button>
            <button type="submit" form="sf-form" className="btn btn-primary btn-lg">{s ? 'Save changes' : <><Icon name="plus" />Add to team</>}</button>
          </div>
        </div>
      )}
    >
      <div className="staff-preview" style={{ '--hue': f.hue }}>
        <Avatar name={f.name || '?'} hue={f.hue} size="xl" ring />
        <div>
          <strong>{f.name.trim() || 'New staff member'}</strong>
          <span>{f.role.trim() || 'Role'}</span>
        </div>
      </div>

      {removeMsg && <p className="alert alert-warn" role="alert"><Icon name="alert" /><span>{removeMsg}</span></p>}
      {s && open > 0 && !removeMsg && <p className="hint"><Icon name="info" />{s.name} has {plural(open, 'booking')} still to come.</p>}

      <form id="sf-form" className="form" noValidate onSubmit={submit}>
        <div className="form-grid">
          <Field label="Name" htmlFor="sf-name" error={errors.name}>
            <input id="sf-name" className="input" type="text" autoCapitalize="words" autoComplete="off" data-autofocus={!s || undefined} value={f.name} placeholder="e.g. Priya" aria-invalid={!!errors.name || undefined} aria-describedby={errors.name ? 'sf-name-err' : undefined} onChange={(e) => set({ name: e.target.value })} />
          </Field>
          <Field label="Phone" htmlFor="sf-phone" optional error={errors.phone}>
            <input id="sf-phone" className="input" type="tel" inputMode="tel" autoComplete="off" value={f.phone} placeholder="98470 00000" aria-invalid={!!errors.phone || undefined} aria-describedby={errors.phone ? 'sf-phone-err' : undefined} onChange={(e) => set({ phone: e.target.value })} />
          </Field>
        </div>
        <Field label="Role" htmlFor="sf-role" error={errors.role}>
          <input id="sf-role" className="input" type="text" autoCapitalize="sentences" autoComplete="off" value={f.role} placeholder="e.g. Hair stylist" aria-invalid={!!errors.role || undefined} aria-describedby={errors.role ? 'sf-role-err' : 'sf-role-hint'} onChange={(e) => set({ role: e.target.value })} />
          <div className="chip-row" id="sf-role-hint" role="group" aria-label="Common roles">
            {ROLE_PRESETS.map((r) => (
              <button key={r} type="button" className="pick-chip" aria-pressed={f.role === r} onClick={() => set({ role: r })}>{r}</button>
            ))}
          </div>
        </Field>
        <fieldset className="field">
          <legend>Colour on the calendar</legend>
          <div className="swatches">
            {STAFF_PALETTE.map((h, i) => {
              const taken = q.team.find((x) => x.hue === h && x.id !== id);
              return (
                <label key={h} className="swatch" style={{ '--sw': h }} title={taken ? `${COLOUR_NAMES[i]} · also used by ${taken.name}` : COLOUR_NAMES[i]}>
                  <input type="radio" name="sf-hue" value={h} checked={f.hue === h} onChange={() => set({ hue: h })} aria-label={`${COLOUR_NAMES[i]}${taken ? `, also used by ${taken.name}` : ''}`} />
                  <span aria-hidden="true"><Icon name="check" /></span>
                </label>
              );
            })}
          </div>
        </fieldset>
      </form>
    </Dialog>
  );
}

/* ------------------------------------------------------------------ Add / edit service */
export function ServiceFormModal({ id }) {
  const { q, data, update } = useStore();
  const ui = useUIApi();
  const s = id ? q.svc(id) : null;
  const [f, setF] = useState(() => ({ name: s?.name || '', cat: s?.cat || 'Hair', dur: s?.dur || 30, price: s ? String(s.price) : '' }));
  const [errors, setErrors] = useState({});
  const [msg, setMsg] = useState('');
  const [armed, twoTap] = useTwoTap();
  const set = (patch) => { setF((x) => ({ ...x, ...patch })); setErrors((e) => ({ ...e, ...Object.fromEntries(Object.keys(patch).map((k) => [k, ''])) })); };

  if (id && !s) return null;
  const cats = [...new Set([...SERVICE_CATEGORIES, ...q.menu.map((x) => x.cat)])];
  const durs = [...new Set([...DURATIONS, Number(f.dur)])].sort((a, b) => a - b);
  const uses = s ? data.visits.filter((v) => v.services.includes(s.id) && v.status === 'completed') : [];
  const lastUse = uses.map((v) => v.date).sort().pop();
  const upcoming = s ? q.state.visits.filter((v) => v.services.includes(s.id) && ['booked', 'waiting', 'in-service'].includes(v.status)).length : 0;

  const submit = (e) => {
    e.preventDefault();
    const errs = {};
    const name = f.name.trim();
    const price = Number(f.price);
    if (!name) errs.name = 'Enter the service name.';
    else if (q.menu.some((x) => x.id !== id && x.name.toLowerCase() === name.toLowerCase())) errs.name = 'A service with this name already exists.';
    if (f.price === '' || !Number.isFinite(price) || price < 0) errs.price = 'Enter the price in rupees.';
    else if (price > 100000) errs.price = 'That price looks too high. Check the amount.';
    setErrors(errs);
    if (errs.name) { document.getElementById('svf-name')?.focus(); return; }
    if (errs.price) { document.getElementById('svf-price')?.focus(); return; }
    if (s) {
      update((d, dq) => M.updateService(d, dq, s.id, { ...f, price }));
      ui.closeModal();
      ui.toast(`${name} saved · ${money(price)} · ${mins(Number(f.dur))}`);
    } else {
      update((d) => M.addService(d, { ...f, price }));
      ui.closeModal();
      ui.toast(`${name} added to the menu`);
    }
  };

  const remove = () => twoTap(() => {
    const r = update((d, dq) => M.removeService(d, dq, s.id));
    if (r.ok) { ui.closeModal(); ui.toast(`${r.name} removed from the menu · past bills are kept`); return; }
    setMsg('Keep at least one service on the menu.');
  });

  return (
    <Dialog
      title={s ? 'Edit service' : 'Add service'}
      subtitle={s ? `${s.cat} · ${mins(s.dur)} · ${money(s.price)}` : 'It appears in walk-ins, bookings and billing at once'}
      lead={<span className="dlg-badge tone-amber" aria-hidden="true"><Icon name="tag" /></span>}
      foot={(
        <div className="foot-split">
          {s ? (
            <button type="button" className={`btn ${armed ? 'btn-danger' : 'btn-ghost danger-text'}`} data-action="remove-service" onClick={remove}>
              <Icon name="trash" />{armed ? 'Tap again to remove' : 'Remove'}
            </button>
          ) : <span />}
          <div className="foot-row">
            <button type="button" className="btn btn-ghost" onClick={ui.closeModal}>Cancel</button>
            <button type="submit" form="svf-form" className="btn btn-primary btn-lg">{s ? 'Save changes' : <><Icon name="plus" />Add service</>}</button>
          </div>
        </div>
      )}
    >
      {msg && <p className="alert alert-warn" role="alert"><Icon name="alert" /><span>{msg}</span></p>}
      {s && (
        <p className="hint"><Icon name="info" />
          {uses.length ? `Done ${plural(uses.length, 'time')}${lastUse ? ` · last ${relDay(lastUse).toLowerCase()}` : ''}` : 'Not done yet'}
          {upcoming ? ` · ${upcoming} still booked` : ''}. Price changes apply to new bills; past receipts keep their price.
        </p>
      )}
      <form id="svf-form" className="form" noValidate onSubmit={submit}>
        <Field label="Service name" htmlFor="svf-name" error={errors.name}>
          <input id="svf-name" className="input" type="text" autoCapitalize="sentences" autoComplete="off" data-autofocus={!s || undefined} value={f.name} placeholder="e.g. Hair smoothening" aria-invalid={!!errors.name || undefined} aria-describedby={errors.name ? 'svf-name-err' : undefined} onChange={(e) => set({ name: e.target.value })} />
        </Field>
        <div className="form-grid even">
          <Field label="Category" htmlFor="svf-cat" labelId="svf-cat-label">
            <Select id="svf-cat" labelledBy="svf-cat-label" value={f.cat} onChange={(v) => set({ cat: v })} options={cats.map((c) => ({ value: c, label: c }))} />
          </Field>
          <Field label="Duration" htmlFor="svf-dur" labelId="svf-dur-label">
            <Select id="svf-dur" labelledBy="svf-dur-label" icon="clock" value={Number(f.dur)} onChange={(v) => set({ dur: v })} options={durs.map((m) => ({ value: m, label: mins(m) }))} />
          </Field>
        </div>
        <Field label="Price" htmlFor="svf-price" error={errors.price}>
          <div className="money-input">
            <span aria-hidden="true">₹</span>
            <input id="svf-price" className="input" type="text" inputMode="numeric" autoComplete="off" value={f.price} placeholder="0" aria-invalid={!!errors.price || undefined} aria-describedby={errors.price ? 'svf-price-err' : undefined} onChange={(e) => set({ price: e.target.value.replace(/[^\d]/g, '') })} />
          </div>
        </Field>
      </form>
    </Dialog>
  );
}
