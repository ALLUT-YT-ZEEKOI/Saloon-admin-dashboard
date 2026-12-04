import Icon from './Icon.jsx';
import Dialog from './Dialog.jsx';
import { Pill } from './ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUI, useUIApi } from '../store/UIProvider.jsx';
import { useActions } from '../store/useActions.js';
import { plural, today } from '../lib/format.js';

export const GUIDE_KEY = 'v1-salon-react:guide';

/** The four steps every visit goes through, in the words the front desk uses. */
const STEPS = [
  { icon: 'userPlus', title: 'Client comes in', text: <>Tap <b>Add walk-in</b> for someone at the door, or <b>Book appointment</b> for a later time.</> },
  { icon: 'door', title: 'Client arrives', text: <>Press <b>Check in</b>. They join the waiting queue until a stylist is free.</> },
  { icon: 'chair', title: 'Service starts', text: <>Press <b>Start service</b> when they sit in the chair. The stylist shows as busy.</> },
  { icon: 'receipt', title: 'Bill & payment', text: <>Press <b>Finish & bill</b>, choose Cash, UPI or Card, then print or share the receipt.</> },
];

/** Live counts for each step, so the guide doubles as a picture of the day. */
function useStepCounts() {
  const { q } = useStore();
  const T = today();
  const day = q.visitsOn(T);
  const n = (s) => day.filter((v) => v.status === s).length;
  return [`${n('booked')} booked`, `${n('waiting')} waiting`, `${n('in-service')} in the chair`, `${q.paidOn(T).length} paid`];
}

function Steps({ counts }) {
  return (
    <ol className="guide-steps">
      {STEPS.map((s, i) => (
        <li key={s.title} className="guide-step">
          <span className="gs-ic" aria-hidden="true"><Icon name={s.icon} /><b>{i + 1}</b></span>
          <span className="gs-text">
            <strong>{s.title}{counts && <em className="gs-count num">{counts[i]}</em>}</strong>
            <span>{s.text}</span>
          </span>
        </li>
      ))}
    </ol>
  );
}

/** Dismissible "how a visit works" card at the top of Today. */
export function GuideCard() {
  const { prefs } = useUI();
  const ui = useUIApi();
  const counts = useStepCounts();
  if (!prefs.guide) return null;
  const hide = () => {
    try { localStorage.setItem(GUIDE_KEY, 'hidden'); } catch { /* private mode */ }
    ui.setPref('guide', false);
    ui.toast('Guide hidden. Open it again any time from the menu → How it works.');
  };
  return (
    <section className="guide-card" aria-labelledby="guide-h">
      <div className="guide-head">
        <div>
          <h2 id="guide-h">How a visit works</h2>
          <p>Every client moves through these four steps. The button on each row always shows the next one.</p>
        </div>
        <button type="button" className="btn btn-secondary btn-sm" data-action="hide-guide" onClick={hide}>Got it</button>
      </div>
      <Steps counts={counts} />
    </section>
  );
}

/** "How it works" pop-up: the steps, what each colour means, and shortcuts. */
export function HelpModal() {
  const ui = useUIApi();
  const { prefs } = useUI();
  const show = () => {
    try { localStorage.removeItem(GUIDE_KEY); } catch { /* private mode */ }
    ui.setPref('guide', true);
    ui.closeModal();
    ui.navigate('today');
  };
  const st = (cls, label) => ({ cls, label, text: label });
  return (
    <Dialog
      title="How it works"
      subtitle="The front desk in four steps"
      lead={<span className="dlg-badge tone-navy" aria-hidden="true"><Icon name="info" /></span>}
      foot={(
        <div className="foot-row">
          {!prefs.guide && <button type="button" className="btn btn-ghost" onClick={show}>Show guide on Today</button>}
          <button type="button" className="btn btn-primary" onClick={ui.closeModal}>Got it</button>
        </div>
      )}
    >
      <Steps />
      <h3 className="help-h">What the colours mean</h3>
      <ul className="help-legend">
        <li><Pill st={st('booked', 'Booked')} /><span>Has a time today, not here yet.</span></li>
        <li><Pill st={st('waiting', 'Waiting')} /><span>Arrived and waiting for a stylist.</span></li>
        <li><Pill st={st('service', 'In service')} /><span>In the chair now.</span></li>
        <li><Pill st={st('late', 'Late')} /><span>More than 10 minutes past their time.</span></li>
        <li><Pill st={st('done', 'Paid')} /><span>Finished and paid.</span></li>
      </ul>
      <h3 className="help-h">Where things are</h3>
      <ul className="help-where">
        <li><Icon name="home" /><span><b>Today</b> — who is next, the waiting queue and which stylists are free.</span></li>
        <li><Icon name="cal" /><span><b>Appointments</b> — any day's bookings. Tap an empty space to book that time.</span></li>
        <li><Icon name="users" /><span><b>Clients</b> — phone numbers, past visits and money due.</span></li>
        <li><Icon name="scissors" /><span><b>Staff</b> — who is on duty and each stylist's list.</span></li>
        <li><Icon name="receipt" /><span><b>Billing</b> — today's money, unpaid bills and receipts.</span></li>
        <li><Icon name="tag" /><span><b>Services & prices</b> — the menu, times and prices.</span></li>
      </ul>
      <p className="help-keys">On a computer: <kbd className="kbd">W</kbd> add walk-in · <kbd className="kbd">B</kbd> book · <kbd className="kbd">/</kbd> search · <kbd className="kbd">1</kbd>–<kbd className="kbd">6</kbd> pages · <kbd className="kbd">Esc</kbd> close</p>
    </Dialog>
  );
}

/** Phone / tablet "+" sheet: every way to add something, from any page. */
export function QuickModal() {
  const { q } = useStore();
  const ui = useUIApi();
  const A = useActions();
  const due = q.unpaidBills().length;
  const items = [
    { icon: 'userPlus', label: 'Add walk-in', sub: 'Someone at the door now', go: () => A.walkIn(), tone: 'navy' },
    { icon: 'calPlus', label: 'Book appointment', sub: 'Pick a day, time and stylist', go: () => A.book(), tone: 'navy' },
    { icon: 'user', label: 'Add client', sub: 'Save a name and phone number', go: () => { ui.closeModal(); A.addClient(); }, tone: 'teal' },
    ...(due ? [{ icon: 'receipt', label: 'Collect payment', sub: `${plural(due, 'unpaid bill')} waiting`, go: () => { ui.closeModal(); ui.navigate('billing'); }, tone: 'danger' }] : []),
  ];
  return (
    <Dialog title="Add new" subtitle="What would you like to do?">
      <ul className="quick-list">
        {items.map((it) => (
          <li key={it.label}>
            <button type="button" className="quick-item" onClick={it.go}>
              <span className={`kpi-ic tone-${it.tone}`} aria-hidden="true"><Icon name={it.icon} /></span>
              <span className="qi-text"><strong>{it.label}</strong><small>{it.sub}</small></span>
              <Icon name="right" className="qi-go" />
            </button>
          </li>
        ))}
      </ul>
    </Dialog>
  );
}
