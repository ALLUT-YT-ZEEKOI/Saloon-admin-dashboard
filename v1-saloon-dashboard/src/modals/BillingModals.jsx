import { useEffect, useRef, useState } from 'react';
import Dialog from '../components/Dialog.jsx';
import Select from '../components/Select.jsx';
import Icon from '../components/Icon.jsx';
import Logo from '../components/Logo.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUIApi } from '../store/UIProvider.jsx';
import { useActions } from '../store/useActions.js';
import { SALON } from '../lib/constants.js';
import { sumTotal } from '../lib/queries.js';
import { dateKey, fmtDateYear, fmtStamp, fmtTime, minOfMs, mins, money, today } from '../lib/format.js';
import { MethodPicker, serviceOptions, TotalRow, Who } from './shared.jsx';

const METHOD_ERROR = 'Choose how the client paid: Cash, UPI or Card.';

/* ------------------------------------------------------------------ Finish & bill */
export function CheckoutModal({ visitId }) {
  const { q, data } = useStore();
  const ui = useUIApi();
  const A = useActions();
  const v = q.visitBy(visitId);
  const [items, setItems] = useState(() => [...(v?.services || [])]);
  const [method, setMethod] = useState(null);
  const [error, setError] = useState('');
  const [saving, setSaving] = useState(false);
  const busy = useRef(false);

  if (!v) return null;
  const total = q.priceOf(items);
  const elapsed = v.startedAt ? Math.max(0, Math.round((Date.now() - v.startedAt) / 60000)) : null;

  const settle = (paid) => {
    if (busy.current) return;
    if (paid && !method) { setError(METHOD_ERROR); document.getElementById('pm-Cash')?.focus(); return; }
    busy.current = true;
    setSaving(true);
    A.settle(visitId, items, paid ? method : null);
  };

  return (
    <Dialog
      title="Finish & bill"
      subtitle="Confirm services, then record the payment"
      foot={(
        <>
          <button type="button" className="btn btn-primary btn-block btn-lg" data-action="co-pay" disabled={saving} onClick={() => settle(true)}>
            <Icon name="check" />{method ? `Record ${money(total)} by ${method}` : `Record ${money(total)} payment`}
          </button>
          <button type="button" className="btn btn-ghost btn-block" data-action="co-later" disabled={saving} onClick={() => settle(false)}>Save bill as unpaid</button>
        </>
      )}
    >
      <Who
        name={q.clientName(v)}
        sub={`with ${q.staffName(v.staffId)} · started ${fmtTime(v.start)}${elapsed != null ? ` · ${mins(elapsed)} ago` : ''}`}
      />
      <section className="bill-card">
        <h3 className="sec-title">Services</h3>
        <ul className="bill-lines" role="list">
          {items.map((id, i) => {
            const s = q.svc(id);
            return (
              <li key={`${id}-${i}`}>
                <span className="bl-name">{s.name}<small>{mins(s.dur)}</small></span>
                <span className="bl-amt num">{money(s.price)}</span>
                {items.length > 1
                  ? <button type="button" className="icon-btn sm" data-action="co-remove" aria-label={`Remove ${s.name}`} onClick={() => setItems((x) => x.filter((_, j) => j !== i))}><Icon name="x" /></button>
                  : <span className="bl-spacer" />}
              </li>
            );
          })}
        </ul>
        <div className="add-line">
          <Select
            id="co-add"
            ariaLabel="Add another service"
            value=""
            onChange={(val) => setItems((x) => [...x, val])}
            options={serviceOptions(q.menu)}
            placeholder="Add another service…"
            icon="plus"
            searchable
            searchPlaceholder="Search services"
            size="sm"
          />
        </div>
        <TotalRow amount={total} sub={`${items.length} ${items.length === 1 ? 'service' : 'services'}`} />
      </section>
      <MethodPicker value={method} onChange={(m) => { setMethod(m); setError(''); }} error={error} />
    </Dialog>
  );
}

/* ------------------------------------------------------------------ Collect an unpaid bill */
export function PaymentModal({ billId }) {
  const { q } = useStore();
  const A = useActions();
  const b = q.billBy(billId);
  const [method, setMethod] = useState(null);
  const [error, setError] = useState('');
  const [saving, setSaving] = useState(false);
  const busy = useRef(false);
  if (!b) return null;
  const c = q.clientBy(b.clientId);

  const confirm = () => {
    if (busy.current) return;
    if (!method) { setError(METHOD_ERROR); document.getElementById('pm-Cash')?.focus(); return; }
    busy.current = true;
    setSaving(true);
    A.pay(billId, method);
  };

  return (
    <Dialog
      title="Collect payment"
      subtitle={`Bill #${b.no}`}
      foot={(
        <button type="button" className="btn btn-primary btn-block btn-lg" data-action="pay-confirm" disabled={saving} onClick={confirm}>
          <Icon name="check" />{method ? `Record ${money(b.total)} by ${method}` : `Record ${money(b.total)} payment`}
        </button>
      )}
    >
      <Who name={c?.name} sub={`Billed ${fmtStamp(b.createdAt)}${b.staffId ? ` · ${q.staffName(b.staffId)}` : ''}`} />
      <section className="bill-card">
        <h3 className="sec-title">Services</h3>
        <ul className="bill-lines" role="list">
          {b.items.map((i, k) => <li key={k}><span className="bl-name">{i.name}</span><span className="bl-amt num">{money(i.price)}</span></li>)}
        </ul>
        <TotalRow label="Amount due" amount={b.total} />
      </section>
      <MethodPicker value={method} onChange={(m) => { setMethod(m); setError(''); }} error={error} />
    </Dialog>
  );
}

/* ------------------------------------------------------------------ Receipt */
export function ReceiptModal({ billId, confirm }) {
  const { q } = useStore();
  const ui = useUIApi();
  const A = useActions();
  const b = q.billBy(billId);
  const announced = useRef(false);

  const banner = b && confirm
    ? (b.status === 'paid'
      ? { cls: 'is-paid', icon: 'checkCircle', title: `${money(b.total)} received by ${b.method}`, sub: `Collected today: ${money(sumTotal(q.paidOn(today())))}` }
      : { cls: 'is-due', icon: 'receipt', title: `Bill #${b.no} saved as unpaid`, sub: `${money(b.total)} to collect · listed under Billing → Outstanding` })
    : null;

  useEffect(() => {
    if (banner && !announced.current) { announced.current = true; ui.announce(`${banner.title}. ${banner.sub}`); }
  }, [banner, ui]);

  if (!b) return null;
  const c = q.clientBy(b.clientId);
  const at = b.paidAt || b.createdAt;

  return (
    <Dialog
      title={`Receipt #${b.no}`}
      subtitle={b.status === 'paid' ? `Paid · ${fmtStamp(b.paidAt)}` : 'Payment due'}
      bodyClass="receipt-body"
      foot={b.status === 'paid'
        ? (
          <div className="foot-row">
            <button type="button" className="btn btn-secondary" data-action="print" onClick={() => window.print()}><Icon name="print" />Print</button>
            <button type="button" className="btn btn-primary" data-action="close-sheet" onClick={ui.closeModal}>Done</button>
          </div>
        ) : (
          <>
            <button type="button" className="btn btn-primary btn-block btn-lg" data-action="collect" onClick={() => A.collect(b.id, { replace: true })}>Collect {money(b.total)}</button>
            <button type="button" className="btn btn-ghost btn-block" onClick={ui.closeModal}>Close</button>
          </>
        )}
    >
      {banner && (
        <div className={`confirm-banner ${banner.cls}`}>
          <span className="cb-ic" aria-hidden="true"><Icon name={banner.icon} /></span>
          <div><strong>{banner.title}</strong><span className="num">{banner.sub}</span></div>
        </div>
      )}
      <article className="receipt" aria-label={`Receipt ${b.no}`}>
        <header className="r-head">
          <span className="r-logo" aria-hidden="true"><Logo /></span>
          <p className="r-salon">{SALON.name}</p>
          <p className="r-place">{SALON.place}</p>
        </header>
        <dl className="r-meta">
          <div><dt>Receipt</dt><dd className="num">#{b.no}</dd></div>
          <div><dt>Date</dt><dd>{fmtDateYear(dateKey(new Date(at)))}, {fmtTime(minOfMs(at))}</dd></div>
          <div><dt>Client</dt><dd>{c?.name}{c?.phone && <span className="sub num">{c.phone}</span>}</dd></div>
          {b.staffId && <div><dt>Stylist</dt><dd>{q.staffName(b.staffId)}</dd></div>}
        </dl>
        <table className="r-items">
          <thead><tr><th scope="col">Service</th><th scope="col" className="num">Amount</th></tr></thead>
          <tbody>{b.items.map((i, k) => <tr key={k}><td>{i.name}</td><td className="num">{money(i.price)}</td></tr>)}</tbody>
          <tfoot><tr><th scope="row">Total</th><td className="num">{money(b.total)}</td></tr></tfoot>
        </table>
        {b.status === 'paid'
          ? <p className="r-paid"><Icon name="checkCircle" />Paid by {b.method} · {fmtStamp(b.paidAt)}</p>
          : <p className="r-due">Payment due · {money(b.total)}</p>}
        <p className="r-thanks">Thank you for visiting. See you again soon!</p>
        <p className="r-powered">Vee One · Salon Management</p>
      </article>
    </Dialog>
  );
}
