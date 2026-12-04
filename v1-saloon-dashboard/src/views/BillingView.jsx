import Icon from '../components/Icon.jsx';
import Select from '../components/Select.jsx';
import { Avatar, Empty, PageHead, SegTabs } from '../components/ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUI, useUIApi } from '../store/UIProvider.jsx';
import { useActions } from '../store/useActions.js';
import { METHODS, METHOD_ICON } from '../lib/constants.js';
import { sumTotal } from '../lib/queries.js';
import { addDays, dateKey, fmtStamp, money, parseKey, plural, today, WD } from '../lib/format.js';

const METHOD_TONE = { Cash: 'ok', UPI: 'navy', Card: 'amber' };

export default function BillingView() {
  const { q, data } = useStore();
  const { prefs, flash } = useUI();
  const ui = useUIApi();
  const A = useActions();
  const T = today();

  const paidToday = q.paidOn(T);
  const collected = sumTotal(paidToday);
  const unpaid = q.unpaidBills();
  const since = prefs.billRange === 'today' ? T : prefs.billRange === '7d' ? addDays(T, -6) : prefs.billRange === '30d' ? addDays(T, -29) : '0000-00-00';
  const paid = q.paidSince(since).sort((a, b) => b.paidAt - a.paidAt);
  const tab = prefs.billTab;
  const list = tab === 'outstanding' ? unpaid : paid;

  const week = Array.from({ length: 7 }, (_, i) => addDays(T, i - 6)).map((k) => ({ k, sum: sumTotal(q.paidOn(k)) }));
  const weekSum = week.reduce((a, d) => a + d.sum, 0);
  const weekMax = Math.max(1, ...week.map((d) => d.sum));
  const avg = paidToday.length ? Math.round(collected / paidToday.length) : 0;

  return (
    <>
      <PageHead title="Billing" sub="Payments received, receipts to reopen, and bills still to collect." />

      <section className="bill-kpis" aria-label="Billing summary">
        <article className={`kpi kpi-hero ${flash.stat === 'collected' ? 'bump' : ''}`} data-stat="collected">
          <div className="kpi-top"><span className="kpi-label">Collected today</span><span className="kpi-ic tone-ok" aria-hidden="true"><Icon name="wallet" /></span></div>
          <p className="kpi-value num">{money(collected)}</p>
          <div className="split-bar" aria-hidden="true">
            {METHODS.map((m) => {
              const s = sumTotal(paidToday.filter((b) => b.method === m));
              return s ? <i key={m} className={`tone-${METHOD_TONE[m]}`} style={{ flexGrow: s }} /> : null;
            })}
            {!collected && <i className="is-empty" style={{ flexGrow: 1 }} />}
          </div>
          <ul className="split-legend" role="list">
            {METHODS.map((m) => {
              const bills = paidToday.filter((b) => b.method === m);
              return (
                <li key={m}>
                  <span className={`lg-dot tone-${METHOD_TONE[m]}`} aria-hidden="true" />
                  <Icon name={METHOD_ICON[m]} />
                  <span className="sl-m">{m}</span>
                  <b className="num">{money(sumTotal(bills))}</b>
                  <small>{bills.length}</small>
                </li>
              );
            })}
          </ul>
        </article>

        <article className={`kpi ${unpaid.length ? 'is-due' : ''}`}>
          <div className="kpi-top"><span className="kpi-label">Outstanding</span><span className="kpi-ic tone-danger" aria-hidden="true"><Icon name="receipt" /></span></div>
          <p className="kpi-value num">{money(sumTotal(unpaid))}</p>
          <p className="kpi-sub">{unpaid.length ? `${plural(unpaid.length, 'bill')} to collect` : 'Nothing to collect'}</p>
          {unpaid.length > 0 && tab !== 'outstanding' && <button type="button" className="link-btn" onClick={() => ui.setPref('billTab', 'outstanding')}>Review <Icon name="right" /></button>}
        </article>

        <article className="kpi">
          <div className="kpi-top"><span className="kpi-label">Receipts today</span><span className="kpi-ic tone-navy" aria-hidden="true"><Icon name="checkCircle" /></span></div>
          <p className="kpi-value num">{paidToday.length}</p>
          <p className="kpi-sub">Average bill <b className="num">{avg ? money(avg) : '—'}</b></p>
        </article>

        <article className="kpi">
          <div className="kpi-top"><span className="kpi-label">Last 7 days</span><span className="kpi-ic tone-teal" aria-hidden="true"><Icon name="trend" /></span></div>
          <p className="kpi-value num">{money(weekSum)}</p>
          <div className="spark" role="img" aria-label={`Daily takings for the last 7 days: ${week.map((d) => `${WD[parseKey(d.k).getDay()].slice(0, 3)} ${money(d.sum)}`).join(', ')}`}>
            {week.map((d) => (
              <span key={d.k} className={d.k === T ? 'is-today' : ''}>
                <i style={{ height: `${Math.max(4, (d.sum / weekMax) * 100)}%` }} />
                <small>{WD[parseKey(d.k).getDay()].slice(0, 1)}</small>
              </span>
            ))}
          </div>
        </article>
      </section>

      <section className="panel" aria-labelledby="bills-h">
        <div className="panel-head wrap">
          <h2 id="bills-h" className="sr-only">Bills</h2>
          <SegTabs
            label="Show bills"
            value={tab}
            onChange={(v) => ui.setPref('billTab', v)}
            options={[{ value: 'outstanding', label: 'Outstanding', count: unpaid.length }, { value: 'paid', label: 'Paid receipts' }]}
          />
          {tab === 'paid' && (
            <Select
              id="bill-range"
              ariaLabel="Period"
              size="sm"
              icon="cal"
              value={prefs.billRange}
              onChange={(v) => ui.setPref('billRange', v)}
              options={[
                { value: 'today', label: 'Today' },
                { value: '7d', label: 'Last 7 days' },
                { value: '30d', label: 'Last 30 days' },
                { value: 'all', label: 'All time' },
              ]}
              minWidth={170}
              align="end"
            />
          )}
        </div>

        {list.length ? (
          <div className="btable">
            <div className="btable-cols" aria-hidden="true"><span>Client</span><span>Receipt</span><span>{tab === 'paid' ? 'Paid' : 'Billed'}</span><span>Method</span><span className="r">Amount</span><span /></div>
            <ul className="bill-list" role="list">
              {list.map((b) => {
                const c = q.clientBy(b.clientId);
                const names = b.items.map((i) => i.name).join(' + ');
                return (
                  <li key={b.id} className={`bill-row ${flash.visit === b.visitId ? 'flash' : ''}`}>
                    <div className="br-main">
                      <Avatar name={c?.name} size="sm" />
                      <span><strong>{c?.name}</strong><span className="sub">{names}{b.staffId ? ` · ${q.staffName(b.staffId)}` : ''}</span></span>
                    </div>
                    <div className="br-no num">#{b.no}</div>
                    <div className="br-when">{b.status === 'paid' ? fmtStamp(b.paidAt) : fmtStamp(b.createdAt)}</div>
                    <div className="br-method">
                      {b.status === 'paid'
                        ? <span className={`method-badge tone-${METHOD_TONE[b.method]}`}><Icon name={METHOD_ICON[b.method]} />{b.method}</span>
                        : <span className="method-badge tone-danger"><Icon name="clock" />Unpaid</span>}
                    </div>
                    <div className="br-amt num">{money(b.total)}</div>
                    <div className="br-act">
                      {b.status === 'paid'
                        ? <button type="button" className="btn btn-row btn-ghost" data-action="receipt" onClick={() => A.receipt(b.id)}><Icon name="receipt" />Receipt<span className="sr-only"> #{b.no}</span></button>
                        : <button type="button" className="btn btn-row btn-amber" data-action="collect" onClick={() => A.collect(b.id)}>Collect<span className="sr-only"> payment from {c?.name}</span></button>}
                    </div>
                  </li>
                );
              })}
            </ul>
            {tab === 'paid' && (
              <p className="list-total"><span>{plural(paid.length, 'receipt')}</span><strong className="num">{money(sumTotal(paid))}</strong></p>
            )}
          </div>
        ) : tab === 'outstanding'
          ? <Empty icon="checkCircle" title="Every bill is paid">Unpaid bills you save at checkout appear here.</Empty>
          : <Empty icon="receipt" title="No receipts yet">No paid receipts in this period.</Empty>}
      </section>
    </>
  );
}
