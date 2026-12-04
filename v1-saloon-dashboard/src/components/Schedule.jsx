import Icon from './Icon.jsx';
import { Avatar, Empty, Pill } from './ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUI } from '../store/UIProvider.jsx';
import { useActions } from '../store/useActions.js';
import { fmtTime, mins, money } from '../lib/format.js';

/** What each next-step button does, shown on hover so new staff know before they press. */
const HINTS = {
  checkin: 'Client has arrived: moves them to the waiting queue',
  start: 'Client is in the chair: the stylist shows as busy',
  finish: 'Service is done: make the bill and take payment',
  collect: 'Take payment for this unpaid bill',
  receipt: 'View, print or share the receipt',
};

/** Button for a visit's next step (Check in / Start service / Finish & bill / …). */
export function ActionButton({ v, a, name, block }) {
  const A = useActions();
  if (!a) return null;
  const cls = a.tone === 'strong' ? 'btn-primary' : a.tone === 'amber' ? 'btn-amber' : a.tone === 'quiet' ? 'btn-ghost' : 'btn-secondary';
  return (
    <button
      type="button"
      title={HINTS[a.act]}
      className={`btn btn-row ${cls} ${block ? 'btn-block' : ''}`}
      data-action={a.act}
      data-id={a.id || v.id}
      onClick={(e) => { e.stopPropagation(); A.run(a, v.id); }}
    >
      {a.act === 'finish' && <Icon name="receipt" />}
      {a.act === 'start' && <Icon name="chair" />}
      {a.act === 'checkin' && <Icon name="door" />}
      {a.label}
      <span className="sr-only"> for {name}</span>
    </button>
  );
}

export function VisitRow({ v, showKind = true }) {
  const { q } = useStore();
  const { flash } = useUI();
  const A = useActions();
  const st = q.statusOf(v);
  const a = q.actionOf(v);
  const c = q.clientBy(v.clientId);
  const staff = v.staffId ? q.staffBy(v.staffId) : null;
  const [hm, ap] = fmtTime(v.start).split(' ');

  return (
    <li className={`vrow is-${st.cls} ${flash.visit === v.id ? 'flash' : ''}`} data-visit={v.id} onClick={() => A.openVisit(v.id)}>
      <div className="vrow-time">
        <span className="num">{hm}</span><span className="ap">{ap}</span>
        {showKind && v.kind === 'walk-in' && <span className="tag">Walk-in</span>}
      </div>
      <div className="vrow-client">
        <Avatar name={c?.name} size="sm" />
        <span className="vc-text">
          <button type="button" className="vrow-name" data-action="open-visit" onClick={(e) => { e.stopPropagation(); A.openVisit(v.id); }}>{c?.name}</button>
          <span className="sub num">{c?.phone || 'No phone'}</span>
        </span>
      </div>
      <div className="vrow-service">
        <span className="vs-name">{q.servicesText(v.services)}</span>
        <span className="sub">{mins(q.duration(v))} · <span className="num">{money(q.priceOf(v.services))}</span></span>
      </div>
      <div className="vrow-staff">
        {staff
          ? <><span className="staff-chip" style={{ '--hue': staff.hue }}><i aria-hidden="true" />{staff.name}</span></>
          : <span className="muted">Any stylist</span>}
      </div>
      <div className="vrow-status">
        <Pill st={st} />
        {st.detail && <span className="vrow-sdetail">{st.detail}</span>}
      </div>
      <div className="vrow-action">
        <ActionButton v={v} a={a} name={c?.name} />
      </div>
    </li>
  );
}

export function ScheduleList({ list, empty, emptyAction }) {
  if (!list.length) return <Empty icon="cal" title="All clear">{empty}{emptyAction}</Empty>;
  return (
    <div className="sched">
      <div className="sched-cols" aria-hidden="true">
        <span>Time</span><span>Client</span><span>Service</span><span>Stylist</span><span>Status</span><span />
      </div>
      <ul className="schedule-list" role="list">
        {list.map((v) => <VisitRow key={v.id} v={v} />)}
      </ul>
    </div>
  );
}
