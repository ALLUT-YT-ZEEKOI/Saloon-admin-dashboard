import { useRef, useState } from 'react';
import Dialog from '../components/Dialog.jsx';
import Select from '../components/Select.jsx';
import ClientCombobox from '../components/ClientCombobox.jsx';
import Icon from '../components/Icon.jsx';
import { Avatar, Field } from '../components/ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUIApi } from '../store/UIProvider.jsx';
import * as M from '../lib/mutations.js';
import { fmtTime, nowMin, plural, relDay } from '../lib/format.js';
import { serviceOptions, SvcInfo } from './shared.jsx';

export default function WalkInModal({ clientId }) {
  const { q, data, update } = useStore();
  const ui = useUIApi();
  const c = clientId ? q.clientBy(clientId) : null;
  const [name, setName] = useState(c?.name || '');
  const [phone, setPhone] = useState(c?.phone || '');
  const [service, setService] = useState('');
  const [staffId, setStaffId] = useState('');
  const [errors, setErrors] = useState({});
  const saving = useRef(false);

  const s = service ? q.svc(service) : null;
  const dur = s?.dur || 30;
  const n = nowMin();
  const match = q.findClientByName(name);
  const mst = match ? q.clientStats(match) : null;

  const rows = q.team.map((st) => {
    const sn = q.staffNow(st);
    return sn.state === 'off' ? { st, off: true, at: Infinity } : { st, off: false, at: q.freeAt(st.id, dur) };
  }).sort((a, b) => a.at - b.at);
  const freeCount = rows.filter((r) => !r.off && r.at <= n + 2).length;

  let est = 'They wait in the queue until you start their service.';
  if (staffId && s) {
    const at = q.freeAt(staffId, s.dur);
    est = at <= n + 2 ? `${q.staffName(staffId)} can start right away.` : `Estimated start with ${q.staffName(staffId)}: ${fmtTime(at)}.`;
  } else if (staffId) est = '';

  const onName = (v) => {
    setName(v);
    setErrors((e) => ({ ...e, name: '' }));
    const m = q.findClientByName(v);
    if (m && !phone) setPhone(m.phone);
  };

  const submit = (e) => {
    e.preventDefault();
    if (saving.current) return;
    const errs = {};
    if (!name.trim()) errs.name = "Enter the client's name.";
    if (!service) errs.service = 'Choose a service.';
    setErrors(errs);
    if (errs.name) { document.getElementById('wi-name')?.focus(); return; }
    if (errs.service) { document.getElementById('wi-service')?.focus(); return; }
    saving.current = true;
    const r = update((d, dq) => M.addWalkIn(d, dq, { name, phone, serviceId: service, staffId }));
    ui.closeModal();
    ui.setFlash({ visit: r.visit.id });
    ui.toast(`${r.client.name} added to the waiting queue · #${r.pos}`);
  };

  return (
    <Dialog
      title="Add walk-in"
      subtitle={freeCount ? `${plural(freeCount, 'stylist')} free right now` : 'All stylists are busy — they will join the queue'}
      lead={<span className="dlg-badge tone-navy" aria-hidden="true"><Icon name="userPlus" /></span>}
      foot={(
        <div className="foot-row">
          <button type="button" className="btn btn-ghost" onClick={ui.closeModal}>Cancel</button>
          <button type="submit" form="wi-form" className="btn btn-primary btn-lg"><Icon name="plus" />Add to waiting queue</button>
        </div>
      )}
    >
      <form id="wi-form" className="form" noValidate onSubmit={submit}>
        <div className="form-grid">
          <Field
            label="Client"
            htmlFor="wi-name"
            error={errors.name}
            hintId="wi-name-hint"
            hint={match
              ? <span className="hint-match"><Icon name="checkCircle" />Returning client · {plural(mst.visits, 'visit')}{mst.last ? ` · last ${relDay(mst.last).toLowerCase()}` : ''}</span>
              : name.trim() ? 'New client — they will be added to Clients.' : 'Start typing — returning clients are suggested.'}
          >
            <ClientCombobox
              id="wi-name"
              value={name}
              onChange={onName}
              onPick={(cl) => { setName(cl.name); setPhone(cl.phone); setErrors((x) => ({ ...x, name: '' })); }}
              clients={data.clients}
              statsOf={q.clientStats}
              invalid={!!errors.name}
              describedBy={errors.name ? 'wi-name-err' : 'wi-name-hint'}
              autoFocus={!c}
            />
          </Field>
          <Field label="Phone" htmlFor="wi-phone" optional>
            <input id="wi-phone" className="input" type="tel" inputMode="tel" autoComplete="off" placeholder="98470 00000" value={phone} onChange={(e) => setPhone(e.target.value)} />
          </Field>
        </div>

        <Field label="Service" htmlFor="wi-service" labelId="wi-service-label" error={errors.service}>
          <Select
            id="wi-service"
            labelledBy="wi-service-label"
            value={service}
            onChange={(v) => { setService(v); setErrors((x) => ({ ...x, service: '' })); }}
            options={serviceOptions(q.menu)}
            placeholder="Choose a service"
            searchable
            searchPlaceholder="Search services"
            invalid={!!errors.service}
            describedBy={errors.service ? 'wi-service-err' : undefined}
          />
          <SvcInfo s={s} />
        </Field>

        <fieldset className="field">
          <legend>Stylist</legend>
          <div className="choices">
            <label className="choice">
              <input type="radio" name="wi-staff" value="" checked={staffId === ''} onChange={() => setStaffId('')} />
              <span className="avatar av-sm av-ghost" aria-hidden="true"><Icon name="queue" /></span>
              <span className="choice-body"><span className="choice-title">Any stylist</span><span className="choice-sub">First free stylist takes them</span></span>
              <span className="choice-check" aria-hidden="true"><Icon name="check" /></span>
            </label>
            {rows.map(({ st, off, at }) => {
              const now = !off && at <= n + 2;
              return (
                <label key={st.id} className={`choice ${off ? 'is-disabled' : ''}`}>
                  <input type="radio" name="wi-staff" value={st.id} checked={staffId === st.id} disabled={off} onChange={() => setStaffId(st.id)} />
                  <Avatar name={st.name} hue={st.hue} size="sm" status={off ? 'off' : now ? 'free' : 'busy'} />
                  <span className="choice-body">
                    <span className="choice-title">{st.name}</span>
                    <span className={`choice-sub state is-${off ? 'off' : now ? 'free' : 'busy'}`}>{off ? 'Off today' : now ? 'Available now' : `Free at ${fmtTime(at)}`}</span>
                  </span>
                  <span className="choice-check" aria-hidden="true"><Icon name="check" /></span>
                </label>
              );
            })}
          </div>
          {est && <p className="hint" aria-live="polite"><Icon name="clock" />{est}</p>}
        </fieldset>
      </form>
    </Dialog>
  );
}
