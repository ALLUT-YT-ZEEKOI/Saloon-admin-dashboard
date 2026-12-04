import { useState } from 'react';
import Icon from '../components/Icon.jsx';
import { Empty, PageHead, SegTabs } from '../components/ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useActions } from '../store/useActions.js';
import { addDays, mins, money, plural, today } from '../lib/format.js';

export default function ServicesView() {
  const { q, data } = useStore();
  const A = useActions();
  const [cat, setCat] = useState('all');
  const [query, setQuery] = useState('');
  const since = addDays(today(), -30);

  const done30 = {};
  data.visits.filter((v) => v.status === 'completed' && v.date >= since)
    .forEach((v) => v.services.forEach((id) => { done30[id] = (done30[id] || 0) + 1; }));
  const top = q.menu.slice().sort((a, b) => (done30[b.id] || 0) - (done30[a.id] || 0))[0];
  const cats = [...new Set(q.menu.map((s) => s.cat))];
  const avg = q.menu.length ? Math.round(q.menu.reduce((a, s) => a + s.price, 0) / q.menu.length) : 0;

  const qq = query.trim().toLowerCase();
  const shown = q.menu.filter((s) => (cat === 'all' || s.cat === cat) && (!qq || s.name.toLowerCase().includes(qq)));
  const groups = cats.map((c) => ({ c, list: shown.filter((s) => s.cat === c) })).filter((g) => g.list.length);

  return (
    <>
      <PageHead
        title="Services & prices"
        sub="What the salon offers, how long each service takes and what it costs."
        actions={<button type="button" className="btn btn-primary" data-action="add-service" onClick={() => A.serviceForm()}><Icon name="plus" />Add service</button>}
      />

      <section className="kpis kpis-4" aria-label="Menu summary">
        <article className="kpi kpi-mini"><span className="kpi-ic tone-navy" aria-hidden="true"><Icon name="tag" /></span><div><p className="kpi-label">Services</p><p className="kpi-value num">{q.menu.length}</p></div></article>
        <article className="kpi kpi-mini"><span className="kpi-ic tone-teal" aria-hidden="true"><Icon name="grid" /></span><div><p className="kpi-label">Categories</p><p className="kpi-value num">{cats.length}</p></div></article>
        <article className="kpi kpi-mini"><span className="kpi-ic tone-ok" aria-hidden="true"><Icon name="cash" /></span><div><p className="kpi-label">Average price</p><p className="kpi-value num">{money(avg)}</p></div></article>
        <article className="kpi kpi-mini"><span className="kpi-ic tone-amber" aria-hidden="true"><Icon name="star" /></span><div><p className="kpi-label">Most done · 30 days</p><p className="kpi-value kpi-text">{top && done30[top.id] ? top.name : '—'}</p></div></article>
      </section>

      <section className="panel" aria-labelledby="svc-h">
        <div className="panel-head wrap">
          <h2 id="svc-h" className="sr-only">Service list</h2>
          <div className="search-field">
            <Icon name="search" />
            <label htmlFor="svc-q" className="sr-only">Search services</label>
            <input id="svc-q" type="search" placeholder="Search services" value={query} autoComplete="off" onChange={(e) => setQuery(e.target.value)} />
          </div>
          <SegTabs
            size="sm"
            label="Category"
            value={cat}
            onChange={setCat}
            options={[{ value: 'all', label: 'All', count: q.menu.length }, ...cats.map((c) => ({ value: c, label: c, count: q.menu.filter((s) => s.cat === c).length }))]}
          />
        </div>

        {groups.length ? (
          <div className="stable">
            <div className="stable-cols" aria-hidden="true"><span>Service</span><span>Duration</span><span>Done · 30 days</span><span className="r">Price</span><span /></div>
            {groups.map((g) => (
              <div key={g.c} className="svc-group">
                <p className="svc-cat">{g.c}<span>{plural(g.list.length, 'service')}</span></p>
                <ul role="list">
                  {g.list.map((s) => (
                    <li key={s.id}>
                      <button type="button" className="svc-row" data-action="edit-service" onClick={() => A.serviceForm(s.id)}>
                        <span className="sv-name">{s.name}{top?.id === s.id && done30[s.id] ? <span className="tag tag-amber"><Icon name="star" />Popular</span> : null}</span>
                        <span className="sv-dur"><Icon name="clock" />{mins(s.dur)}</span>
                        <span className="sv-count num">{done30[s.id] || 0}</span>
                        <span className="sv-price num">{money(s.price)}</span>
                        <span className="sv-edit" aria-hidden="true"><Icon name="edit" /></span>
                        <span className="sr-only">Edit {s.name}</span>
                      </button>
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
        ) : (
          <Empty icon="tag" title={qq ? `No service matches “${query}”` : 'No services yet'}
            action={<button type="button" className="btn btn-secondary" onClick={() => A.serviceForm()}><Icon name="plus" />Add service</button>} />
        )}
      </section>
    </>
  );
}
