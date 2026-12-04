import { useEffect, useRef, useState } from 'react';
import Dialog from '../components/Dialog.jsx';
import Icon from '../components/Icon.jsx';
import { Avatar, Field, Pill, SegTabs, StateDot } from '../components/ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUIApi } from '../store/UIProvider.jsx';
import { useActions } from '../store/useActions.js';
import * as M from '../lib/mutations.js';
import { ACTIVE } from '../lib/constants.js';
import { byStart } from '../lib/queries.js';
import {
  dateKey, digits, fmtDateLong, fmtDateShort, fmtDateYear, fmtStamp, fmtTime, mins, money, nowMin, parseKey, plural, relDay, today, toHHMM,
} from '../lib/format.js';
import { Who } from './shared.jsx';

/* ------------------------------------------------------------------ Visit details */
export function VisitModal({ id }) {
  const { q } = useStore();
  const ui = useUIApi();
  const A = useActions();
  const [confirm, setConfirm] = useState(null);
  const timer = useRef(0);
  useEffect(() => () => clearTimeout(timer.current), []);

  const v = q.visitBy(id);
  if (!v) return null;
  const c = q.clientBy(v.clientId);
  const b = q.billOf(v);
  const dur = q.duration(v);
  const end = q.visitEnd(v);
  const st = q.statusOf(v);
  const a = q.actionOf(v);
  const T = today();
  const staff = v.staffId ? q.staffBy(v.staffId) : null;

  const canCancel = v.status === 'booked' || v.status === 'waiting';
  const canNoShow = v.status === 'booked' && (v.date < T || (v.date === T && nowMin() > v.start));
  const twoTap = (kind, fn) => {
    if (confirm === kind) { clearTimeout(timer.current); fn(); return; }
    setConfirm(kind);
    clearTimeout(timer.current);
    timer.current = setTimeout(() => setConfirm(null), 4000);
  };
  const dateText = relDay(v.date) === fmtDateShort(v.date) ? fmtDateLong(v.date) : `${relDay(v.date)}, ${fmtDateShort(v.date)}`;

  return (
    <Dialog
      title={v.kind === 'walk-in' ? 'Walk-in' : 'Appointment'}
      subtitle={`${dateText} · ${fmtTime(v.start)}`}
      foot={(
        <>
          {a && (
            <button type="button" className={`btn btn-block btn-lg ${a.tone === 'amber' ? 'btn-amber' : 'btn-primary'}`} data-action={a.act} onClick={() => A.run(a, v.id)}>
              {a.act === 'receipt' ? 'View receipt' : a.label}
            </button>
          )}
          {v.status === 'booked' && v.date === T && (
            <button type="button" className="btn btn-secondary btn-block" data-action="start" onClick={() => A.start(v.id)}>Start service now</button>
          )}
          {(canNoShow || canCancel) && (
            <div className="foot-row">
              {canNoShow && (
                <button type="button" className={`btn ${confirm === 'noshow' ? 'btn-danger' : 'btn-ghost'}`} data-action="v-noshow" onClick={() => twoTap('noshow', () => A.noShow(v.id))}>
                  {confirm === 'noshow' ? 'Tap again to confirm' : 'Mark no-show'}
                </button>
              )}
              {canCancel && (
                <button type="button" className={`btn ${confirm === 'cancel' ? 'btn-danger' : 'btn-ghost'}`} data-action="v-cancel" onClick={() => twoTap('cancel', () => A.cancelVisit(v.id))}>
                  {confirm === 'cancel' ? 'Tap again to cancel' : v.status === 'waiting' ? 'Remove from queue' : 'Cancel appointment'}
                </button>
              )}
            </div>
          )}
        </>
      )}
    >
      <Who
        name={c?.name}
        extra={c?.phone ? <a className="who-sub tel num" href={`tel:${digits(c.phone)}`}><Icon name="phone" />{c.phone}</a> : null}
      >
        <button type="button" className="btn btn-secondary btn-sm push" data-action="open-client" onClick={() => A.openClient(c.id)}>
          <Icon name="user" />Client record
        </button>
      </Who>

      <div className={`visit-status tone-${st.cls}`}>
        <Pill st={st} />
        {st.detail && <span>{st.detail}</span>}
      </div>

      <dl className="kv">
        <div><dt><Icon name="cal" />Date</dt><dd>{dateText}</dd></div>
        <div><dt><Icon name="clock" />Time</dt><dd className="num">{fmtTime(v.start)} – {fmtTime(end)} <span className="muted">· {mins(dur)}</span></dd></div>
        <div><dt><Icon name="sparkle" />Service</dt><dd>{q.servicesText(v.services)}</dd></div>
        <div>
          <dt><Icon name="scissors" />Stylist</dt>
          <dd>{staff ? <span className="inline-person"><Avatar name={staff.name} hue={staff.hue} size="xs" />{staff.name}</span> : <span className="muted">Any stylist</span>}</dd>
        </div>
        <div><dt><Icon name="cash" />Price</dt><dd className="num">{money(q.priceOf(v.services))}</dd></div>
        {v.checkedInAt && <div><dt><Icon name="door" />Arrived</dt><dd>{fmtStamp(v.checkedInAt)}</dd></div>}
        {b && <div><dt><Icon name="receipt" />Bill</dt><dd><span className="num">#{b.no}</span> · {b.status === 'paid' ? `Paid by ${b.method}` : 'Unpaid'}</dd></div>}
      </dl>
      {c?.note && <p className="note"><Icon name="note" />{c.note}</p>}
    </Dialog>
  );
}

/* ------------------------------------------------------------------ Client record */
export function ClientModal({ id }) {
  const { q, update } = useStore();
  const ui = useUIApi();
  const A = useActions();
  const c = q.clientBy(id);
  const [tab, setTab] = useState('history');
  const [editing, setEditing] = useState(false);
  const [note, setNote] = useState(c?.note || '');
  const [details, setDetails] = useState(null); // { name, phone, errors } while editing
  if (!c) return null;

  const saveDetails = () => {
    const errors = {};
    const name = details.name.trim();
    const pd = digits(details.phone);
    if (!name) errors.name = "Enter the client's name.";
    if (pd && pd.length < 10) errors.phone = 'Enter a 10-digit mobile number, or leave it blank.';
    const dupe = pd.length >= 10 ? q.state.clients.find((x) => x.id !== c.id && digits(x.phone).slice(-10) === pd.slice(-10)) : null;
    if (dupe) errors.phone = `This number is already saved for ${dupe.name}.`;
    if (errors.name || errors.phone) {
      setDetails({ ...details, errors });
      document.getElementById(errors.name ? 'ce-name' : 'ce-phone')?.focus();
      return;
    }
    update((d, dq) => M.updateClient(d, dq, c.id, details));
    setDetails(null);
    ui.toast(`${name}'s details saved`);
  };
  const st = q.clientStats(c);
  const history = st.all.filter((v) => !ACTIVE.includes(v.status) || v.date < today())
    .sort((a, b) => (b.date + toHHMM(b.start)).localeCompare(a.date + toHHMM(a.start)));
  const avg = st.visits ? Math.round(st.spent / Math.max(1, history.filter((v) => q.billOf(v)?.status === 'paid').length)) : 0;

  return (
    <Dialog
      title="Client"
      subtitle={`Client since ${fmtDateYear(dateKey(new Date(c.createdAt)))}`}
      foot={(
        <div className="foot-row">
          <button type="button" className="btn btn-secondary" data-action="walkin" onClick={() => A.walkIn({ clientId: c.id })}><Icon name="userPlus" />Add as walk-in</button>
          <button type="button" className="btn btn-primary" data-action="book" onClick={() => A.book({ clientId: c.id })}><Icon name="calPlus" />Book appointment</button>
        </div>
      )}
    >
      <div className="profile-card">
        {details ? (
          <div className="details-edit">
            <div className="form-grid">
              <Field label="Name" htmlFor="ce-name" error={details.errors?.name}>
                <input id="ce-name" className="input" type="text" autoCapitalize="words" autoComplete="off" autoFocus value={details.name} aria-invalid={!!details.errors?.name || undefined} onChange={(e) => setDetails({ ...details, name: e.target.value, errors: { ...details.errors, name: '' } })} />
              </Field>
              <Field label="Phone" htmlFor="ce-phone" error={details.errors?.phone}>
                <input id="ce-phone" className="input" type="tel" inputMode="tel" autoComplete="off" value={details.phone} aria-invalid={!!details.errors?.phone || undefined} onChange={(e) => setDetails({ ...details, phone: e.target.value, errors: { ...details.errors, phone: '' } })} />
              </Field>
            </div>
            <div className="foot-row">
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setDetails(null)}>Cancel</button>
              <button type="button" className="btn btn-primary btn-sm" data-action="save-client" onClick={saveDetails}>Save details</button>
            </div>
          </div>
        ) : (
        <Who
          name={c.name}
          size="xl"
          extra={c.phone
            ? <a className="who-sub tel num" href={`tel:${digits(c.phone)}`}><Icon name="phone" />{c.phone}</a>
            : <span className="who-sub">No phone saved</span>}
        >
          <span className="who-tools push">
            {st.visits >= 3 && <span className="tag tag-amber"><Icon name="star" />Regular</span>}
            <button type="button" className="icon-btn sm" data-action="edit-client" aria-label={`Edit ${c.name}'s name and phone`} onClick={() => setDetails({ name: c.name, phone: c.phone || '', errors: {} })}><Icon name="edit" /></button>
          </span>
        </Who>
        )}
        <dl className="stat-tiles">
          <div><dt>Visits</dt><dd className="num">{st.visits}</dd></div>
          <div><dt>Total spent</dt><dd className="num">{money(st.spent)}</dd></div>
          <div><dt>Avg. bill</dt><dd className="num">{avg ? money(avg) : '—'}</dd></div>
          <div><dt>Last visit</dt><dd>{st.last ? relDay(st.last) : '—'}</dd></div>
        </dl>
      </div>

      {st.due > 0 && <p className="alert alert-warn"><Icon name="alert" /><span><strong>{money(st.due)}</strong> still to collect.</span></p>}
      <div className="client-facts">
        {st.fav && <p className="fact"><Icon name="sparkle" />Usually books <strong>{q.svc(st.fav)?.name}</strong></p>}
        {st.lastStaff && <p className="fact"><Icon name="scissors" />Last seen by <strong>{q.staffName(st.lastStaff)}</strong></p>}
      </div>

      <section className="note-box">
        <div className="note-head">
          <h3 className="sec-title"><Icon name="note" />Notes</h3>
          {!editing && <button type="button" className="btn btn-ghost btn-sm" onClick={() => { setNote(c.note || ''); setEditing(true); }}>{c.note ? 'Edit' : 'Add note'}</button>}
        </div>
        {editing ? (
          <div className="note-edit">
            <label htmlFor="cl-note" className="sr-only">Notes about {c.name}</label>
            <textarea id="cl-note" className="input" rows={3} value={note} onChange={(e) => setNote(e.target.value)} placeholder="Preferences, allergies, colour formula…" autoFocus />
            <div className="foot-row">
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setEditing(false)}>Cancel</button>
              <button type="button" className="btn btn-primary btn-sm" onClick={() => { update((d, dq) => M.updateClientNote(d, dq, c.id, note)); setEditing(false); ui.toast('Note saved'); }}>Save note</button>
            </div>
          </div>
        ) : (
          <p className={c.note ? 'note-text' : 'muted'}>{c.note || 'No notes yet.'}</p>
        )}
      </section>

      <SegTabs
        label="Visits"
        value={tab}
        onChange={setTab}
        options={[{ value: 'history', label: 'Visit history', count: history.length }, { value: 'upcoming', label: 'Upcoming', count: st.upcoming.length }]}
      />
      {tab === 'upcoming' ? (
        st.upcoming.length ? (
          <ul className="hist" role="list">
            {st.upcoming.map((v) => (
              <li key={v.id}>
                <button type="button" data-action="open-visit" onClick={() => A.openVisit(v.id)}>
                  <span className="h-date">{relDay(v.date)}<small className="num">{fmtTime(v.start)}</small></span>
                  <span className="h-main">{q.servicesText(v.services)}<small>{v.staffId ? `with ${q.staffName(v.staffId)}` : 'Any stylist'}</small></span>
                  <Pill st={q.statusOf(v)} size="sm" />
                </button>
              </li>
            ))}
          </ul>
        ) : <p className="empty small">Nothing booked. Use “Book appointment” below.</p>
      ) : history.length ? (
        <ul className="hist" role="list">
          {history.map((v) => {
            const b = q.billOf(v);
            return (
              <li key={v.id}>
                <button type="button" data-action={b ? 'receipt' : 'open-visit'} onClick={() => (b ? A.receipt(b.id) : A.openVisit(v.id))}>
                  <span className="h-date">{fmtDateShort(v.date)}<small>{parseKey(v.date).getFullYear()}</small></span>
                  <span className="h-main">{q.servicesText(v.services)}<small>{v.staffId ? `with ${q.staffName(v.staffId)}` : ''}{b ? ` · #${b.no}` : ''}</small></span>
                  <span className="h-amt">{b
                    ? <><strong className="num">{money(b.total)}</strong><small className={b.status === 'paid' ? '' : 'due'}>{b.status === 'paid' ? b.method : 'Unpaid'}</small></>
                    : <Pill st={q.statusOf(v)} size="sm" />}</span>
                </button>
              </li>
            );
          })}
        </ul>
      ) : <p className="empty small">No visits yet.</p>}
    </Dialog>
  );
}

/* ------------------------------------------------------------------ Add client */
export function AddClientModal({ query = '' }) {
  const { data, update } = useStore();
  const ui = useUIApi();
  const A = useActions();
  const q0 = query.trim();
  const isPhone = digits(q0).length >= 5 && digits(q0).length === q0.replace(/[\s+-]/g, '').length;
  const [name, setName] = useState(isPhone ? '' : q0);
  const [phone, setPhone] = useState(isPhone ? q0 : '');
  const [note, setNote] = useState('');
  const [errors, setErrors] = useState({});

  const submit = (e) => {
    e.preventDefault();
    const errs = {};
    if (!name.trim()) errs.name = "Enter the client's name.";
    const pd = digits(phone);
    if (pd && pd.length < 10) errs.phone = 'Enter a 10-digit mobile number, or leave it blank.';
    const dupe = pd.length >= 10 ? data.clients.find((x) => digits(x.phone).slice(-10) === pd.slice(-10)) : null;
    if (dupe) errs.phone = `This number is already saved for ${dupe.name}.`;
    setErrors(errs);
    if (errs.name) { document.getElementById('ac-name')?.focus(); return; }
    if (errs.phone) { document.getElementById('ac-phone')?.focus(); return; }
    const c = update((d) => M.addClient(d, { name, phone, note }));
    ui.setPref('clientQuery', '');
    ui.toast(`${c.name} saved`);
    A.openClient(c.id, { root: true });
  };

  return (
    <Dialog
      title="Add client"
      subtitle="Save a client to book and bill them faster"
      lead={<span className="dlg-badge tone-navy" aria-hidden="true"><Icon name="userPlus" /></span>}
      foot={(
        <div className="foot-row">
          <button type="button" className="btn btn-ghost" onClick={ui.closeModal}>Cancel</button>
          <button type="submit" form="ac-form" className="btn btn-primary btn-lg">Save client</button>
        </div>
      )}
    >
      <form id="ac-form" className="form" noValidate onSubmit={submit}>
        <Field label="Name" htmlFor="ac-name" error={errors.name}>
          <input id="ac-name" className="input" type="text" autoCapitalize="words" autoComplete="off" data-autofocus value={name} aria-invalid={!!errors.name || undefined} aria-describedby={errors.name ? 'ac-name-err' : undefined} onChange={(e) => { setName(e.target.value); setErrors((x) => ({ ...x, name: '' })); }} />
        </Field>
        <Field label="Phone" htmlFor="ac-phone" error={errors.phone}>
          <input id="ac-phone" className="input" type="tel" inputMode="tel" autoComplete="off" placeholder="98470 00000" value={phone} aria-invalid={!!errors.phone || undefined} aria-describedby={errors.phone ? 'ac-phone-err' : undefined} onChange={(e) => { setPhone(e.target.value); setErrors((x) => ({ ...x, phone: '' })); }} />
        </Field>
        <Field label="Notes" htmlFor="ac-note" optional>
          <textarea id="ac-note" className="input" rows={3} placeholder="Preferences, allergies, colour formula…" value={note} onChange={(e) => setNote(e.target.value)} />
        </Field>
      </form>
    </Dialog>
  );
}

/* ------------------------------------------------------------------ Choose a stylist to start */
export function ChooserModal({ id, note }) {
  const { q, data } = useStore();
  const A = useActions();
  const v = q.visitBy(id);
  if (!v) return null;
  const dur = q.duration(v);
  const n = nowMin();
  const rows = q.team.map((s) => ({ s, sn: q.staffNow(s) }))
    .sort((a, b) => (a.sn.state === 'free' ? 0 : 1) - (b.sn.state === 'free' ? 0 : 1));

  return (
    <Dialog title="Choose a stylist" subtitle="Who will start this service now?">
      <Who name={q.clientName(v)} sub={`${q.servicesText(v.services)} · ${mins(dur)}`} size="md" />
      {note && <p className="alert alert-warn"><Icon name="alert" /><span>{note}</span></p>}
      <ul className="pick-list" role="list">
        {rows.map(({ s, sn }) => {
          const nextBooked = q.visitsOn(today()).filter((x) => x.staffId === s.id && x.status === 'booked' && x.start >= n).sort(byStart)[0];
          const clashSoon = sn.state === 'free' && nextBooked && nextBooked.start < n + dur;
          return (
            <li key={s.id}>
              <button type="button" className={`pick is-${sn.state}`} data-action="start-with" data-staff={s.id} disabled={sn.state !== 'free'} onClick={() => A.startWith(v.id, s.id)}>
                <Avatar name={s.name} hue={s.hue} status={sn.state} />
                <span className="pick-main">
                  <strong>{s.name}</strong>
                  <StateDot state={sn.state}>{sn.label}</StateDot>
                  {clashSoon
                    ? <span className="pick-warn"><Icon name="alert" />Has {q.clientName(nextBooked)} booked at {fmtTime(nextBooked.start)}</span>
                    : sn.state === 'free' ? <span className="sub">{sn.detail}</span> : null}
                </span>
                {sn.state === 'free' && <Icon name="arrowRight" className="pick-go" />}
              </button>
            </li>
          );
        })}
      </ul>
    </Dialog>
  );
}

/* ------------------------------------------------------------------ Confirm */
export function ConfirmModal({ title, body, confirmLabel = 'Confirm', tone, onConfirm }) {
  const ui = useUIApi();
  const A = useActions();
  return (
    <Dialog
      title={title}
      lead={<span className={`dlg-badge tone-${tone === 'danger' ? 'danger' : 'navy'}`} aria-hidden="true"><Icon name={tone === 'danger' ? 'refresh' : 'info'} /></span>}
      foot={(
        <div className="foot-row">
          <button type="button" className="btn btn-ghost" onClick={ui.closeModal}>Cancel</button>
          <button type="button" className={`btn ${tone === 'danger' ? 'btn-danger' : 'btn-primary'}`} data-action="confirm" onClick={() => A[onConfirm]?.()}>{confirmLabel}</button>
        </div>
      )}
    >
      <p className="confirm-text">{body}</p>
    </Dialog>
  );
}
