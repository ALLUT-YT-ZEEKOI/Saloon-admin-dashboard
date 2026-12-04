import Icon from '../components/Icon.jsx';
import { Avatar, PageHead, Pill, Progress, Switch } from '../components/ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useActions } from '../store/useActions.js';
import { useUIApi } from '../store/UIProvider.jsx';
import { ACTIVE, CLOSE_MIN, OPEN_MIN } from '../lib/constants.js';
import { byStart, slotLabel, sumTotal } from '../lib/queries.js';
import { fmtHour, fmtTime, mins, money, nowMin, today } from '../lib/format.js';

export default function StaffView() {
  const { q, data } = useStore();
  const A = useActions();
  const ui = useUIApi();
  const T = today();
  const states = q.team.map((s) => ({ s, sn: q.staffNow(s) }));
  const count = (k) => states.filter((x) => x.sn.state === k).length;

  return (
    <>
      <PageHead
        title="Staff"
        sub="Who is working today, who is free, and what is on each stylist’s list."
        actions={(
          <>
            <button type="button" className="btn btn-secondary" onClick={() => ui.navigate('services')}><Icon name="tag" />Services & prices</button>
            <button type="button" className="btn btn-primary" data-action="add-staff" onClick={() => A.staffForm()}><Icon name="userPlus" />Add staff</button>
          </>
        )}
      />

      <div className="staff-summary" role="list" aria-label="Team right now">
        <span role="listitem" className="ss-item"><span className="dot is-free" aria-hidden="true" /><b className="num">{count('free')}</b> available</span>
        <span role="listitem" className="ss-item"><span className="dot is-busy" aria-hidden="true" /><b className="num">{count('busy')}</b> with clients</span>
        <span role="listitem" className="ss-item"><span className="dot is-off" aria-hidden="true" /><b className="num">{count('off')}</b> off today</span>
        <span role="listitem" className="ss-item ss-sales"><Icon name="wallet" />Team sales today <b className="num">{money(sumTotal(q.paidOn(T)))}</b></span>
      </div>

      <div className="staff-grid">
        {states.map(({ s, sn }) => <StaffCard key={s.id} s={s} sn={sn} />)}
        <button type="button" className="staff-add" onClick={() => A.staffForm()}>
          <span className="sa-ic" aria-hidden="true"><Icon name="userPlus" /></span>
          <strong>Add staff member</strong>
          <span>Name, role and a calendar colour — they can take clients right away.</span>
        </button>
      </div>

      <section className="demo-note" aria-label="Demo data">
        <span className="dn-ic" aria-hidden="true"><Icon name="info" /></span>
        <p><strong>Demo data.</strong> Put clients, bookings and bills back to a fresh demo day around the current time.</p>
        <button type="button" className="btn btn-secondary btn-sm" data-action="reset" onClick={A.confirmReset}><Icon name="refresh" />Reset demo data</button>
      </section>
    </>
  );
}

function StaffCard({ s, sn }) {
  const { q } = useStore();
  const A = useActions();
  const T = today();
  const n = nowMin();
  const onDuty = !q.isOff(s, T);
  const mine = q.visitsOn(T).filter((v) => v.staffId === s.id && !['cancelled', 'no-show'].includes(v.status)).sort(byStart);
  const served = mine.filter((v) => v.status === 'completed').length;
  const toCome = mine.filter((v) => ACTIVE.includes(v.status));
  const sales = sumTotal(q.paidOn(T).filter((b) => b.staffId === s.id));
  const load = q.staffLoad(s.id, T);
  const nx = onDuty ? q.nextAvailable(s.id, T, 30, 0) : null;
  const upNext = toCome.filter((v) => v.status !== 'in-service').slice(0, 3);
  const cur = sn.visit;
  const curDur = cur ? q.duration(cur) : 0;
  const curPct = cur ? Math.min(1, (n - cur.start) / Math.max(1, curDur)) : 0;
  const curLeft = cur ? cur.start + curDur - n : 0;
  const span = CLOSE_MIN - OPEN_MIN;
  const pos = (m) => `${((Math.max(OPEN_MIN, Math.min(CLOSE_MIN, m)) - OPEN_MIN) / span) * 100}%`;

  return (
    <article className={`staff-card is-${sn.state}`} style={{ '--hue': s.hue }} aria-labelledby={`sc-${s.id}`}>
      <header className="sc-head">
        <Avatar name={s.name} hue={s.hue} size="xl" ring status={sn.state} />
        <div className="sc-title">
          <h2 id={`sc-${s.id}`}>{s.name}</h2>
          <p>{s.role}</p>
        </div>
        <div className="sc-head-tools">
          <Switch checked={onDuty} onChange={() => A.toggleDuty(s.id)} label={onDuty ? 'On duty' : 'Off'} srLabel={`— ${s.name}`} />
          <button type="button" className="icon-btn sm sc-edit" data-action="edit-staff" aria-label={`Edit ${s.name}`} onClick={() => A.staffForm(s.id)}><Icon name="edit" /></button>
        </div>
      </header>

      <div className={`sc-now is-${sn.state}`}>
        {sn.state === 'busy' && cur ? (
          <>
            <div className="sc-now-top">
              <span className="sc-label"><span className="live-dot" aria-hidden="true" />With a client</span>
              <span className="sc-left num">{curLeft > 0 ? `${mins(curLeft)} left` : 'Over time'}</span>
            </div>
            <button type="button" className="sc-now-client" onClick={() => A.openVisit(cur.id)}>
              <Avatar name={q.clientName(cur)} size="sm" />
              <span><strong>{q.clientName(cur)}</strong><small>{q.servicesText(cur.services)} · until {fmtTime(cur.start + curDur)}</small></span>
            </button>
            <Progress value={curPct} tone="hue" size="sm" label={`${s.name}'s current service progress`} />
          </>
        ) : sn.state === 'free' ? (
          <>
            <div className="sc-now-top"><span className="sc-label"><Icon name="checkCircle" />Available now</span></div>
            <p className="sc-now-text">{sn.detail}</p>
          </>
        ) : (
          <>
            <div className="sc-now-top"><span className="sc-label"><Icon name="sun" />Off today</span></div>
            <p className="sc-now-text">Turn on duty to take walk-ins and bookings.</p>
          </>
        )}
      </div>

      <div className="sc-day" aria-label={`Today's load ${Math.round(load * 100)} percent`}>
        <div className="sc-day-top">
          <span>Today’s load</span>
          <b className="num">{Math.round(load * 100)}%</b>
        </div>
        <div className="sc-track" aria-hidden="true">
          {mine.map((v) => (
            <i key={v.id} className={`is-${q.statusOf(v).cls}`} style={{ left: pos(v.start), width: `calc(${pos(q.visitEnd(v))} - ${pos(v.start)})` }} />
          ))}
          {n > OPEN_MIN && n < CLOSE_MIN && <b className="sc-now-mark" style={{ left: pos(n) }} />}
        </div>
        <div className="sc-track-axis" aria-hidden="true"><span>{fmtHour(OPEN_MIN)}</span><span>{fmtHour(15 * 60)}</span><span>{fmtHour(CLOSE_MIN)}</span></div>
      </div>

      <dl className="sc-stats">
        <div><dt>Served</dt><dd className="num">{served}</dd></div>
        <div><dt>To come</dt><dd className="num">{toCome.length}</dd></div>
        <div><dt>Sales</dt><dd className="num">{money(sales)}</dd></div>
      </dl>

      <div className="sc-next">
        <p className="sc-sub-title">Up next</p>
        {upNext.length ? (
          <ol className="sc-list" role="list">
            {upNext.map((v) => (
              <li key={v.id}>
                <button type="button" onClick={() => A.openVisit(v.id)}>
                  <span className="sl-time num">{fmtTime(v.start)}</span>
                  <span className="sl-main"><strong>{q.clientName(v)}</strong><small>{q.servicesText(v.services)}</small></span>
                  <Pill st={q.statusOf(v)} size="sm" />
                </button>
              </li>
            ))}
          </ol>
        ) : <p className="sc-empty">{onDuty ? 'No more clients lined up today.' : 'Nothing scheduled.'}</p>}
      </div>

      <footer className="sc-foot">
        {nx
          ? <p className="sc-slot"><Icon name="clock" /><span>Next open 30-min slot<strong>{slotLabel(nx)}</strong></span></p>
          : <p className="sc-slot muted"><Icon name="sun" /><span>Back on duty soon</span></p>}
        <button type="button" className="btn btn-secondary btn-sm" disabled={!onDuty} onClick={() => A.book({ staffId: s.id, date: nx?.date, time: nx?.start })}>
          <Icon name="calPlus" />Book with {s.name}
        </button>
      </footer>
    </article>
  );
}
