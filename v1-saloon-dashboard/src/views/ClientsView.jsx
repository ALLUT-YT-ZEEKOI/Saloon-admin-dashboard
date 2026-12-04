import { useEffect, useRef } from 'react';
import Icon from '../components/Icon.jsx';
import Select from '../components/Select.jsx';
import { Avatar, Empty, PageHead, SegTabs } from '../components/ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUI, useUIApi } from '../store/UIProvider.jsx';
import { useActions } from '../store/useActions.js';
import { addDays, dateKey, digits, money, plural, relDay, today } from '../lib/format.js';

export default function ClientsView() {
  const { q, data } = useStore();
  const { prefs } = useUI();
  const ui = useUIApi();
  const A = useActions();
  const inputRef = useRef(null);
  const T = today();
  const monthAgo = addDays(T, -30);

  const rows = data.clients.map((c) => ({ c, st: q.clientStats(c) }));
  const isNew = ({ c }) => dateKey(new Date(c.createdAt)) >= monthAgo;
  const isRegular = ({ st }) => st.visits >= 3;
  const kpi = {
    total: rows.length,
    regulars: rows.filter(isRegular).length,
    fresh: rows.filter(isNew).length,
    due: rows.filter(({ st }) => st.due > 0),
  };
  const dueSum = kpi.due.reduce((a, r) => a + r.st.due, 0);

  const query = prefs.clientQuery.trim().toLowerCase();
  const qd = digits(query);
  const filters = { all: () => true, regular: isRegular, new: isNew, due: ({ st }) => st.due > 0 };
  const sorters = {
    recent: (a, b) => (b.st.last || '').localeCompare(a.st.last || '') || a.c.name.localeCompare(b.c.name),
    name: (a, b) => a.c.name.localeCompare(b.c.name),
    spend: (a, b) => b.st.spent - a.st.spent || a.c.name.localeCompare(b.c.name),
    visits: (a, b) => b.st.visits - a.st.visits || a.c.name.localeCompare(b.c.name),
  };
  const shown = rows
    .filter(filters[prefs.clientFilter] || filters.all)
    .filter(({ c }) => !query || c.name.toLowerCase().includes(query) || (qd.length >= 3 && digits(c.phone).includes(qd)))
    .sort(sorters[prefs.clientSort] || sorters.recent);

  // Arriving here from the top search keeps typing there; otherwise nothing to do.
  useEffect(() => { if (window.matchMedia('(max-width: 959px)').matches && prefs.clientQuery) inputRef.current?.focus(); }, []); // eslint-disable-line react-hooks/exhaustive-deps

  return (
    <>
      <PageHead
        title="Clients"
        sub="Find a client, see their visits and spend, and book them in."
        actions={<button type="button" className="btn btn-primary" data-action="add-client" onClick={() => A.addClient({ query: prefs.clientQuery })}><Icon name="userPlus" />Add client</button>}
      />

      <section className="kpis kpis-4" aria-label="Client summary">
        <article className="kpi kpi-mini"><span className="kpi-ic tone-navy" aria-hidden="true"><Icon name="users" /></span><div><p className="kpi-label">All clients</p><p className="kpi-value num">{kpi.total}</p></div></article>
        <article className="kpi kpi-mini"><span className="kpi-ic tone-amber" aria-hidden="true"><Icon name="star" /></span><div><p className="kpi-label">Regulars (3+ visits)</p><p className="kpi-value num">{kpi.regulars}</p></div></article>
        <article className="kpi kpi-mini"><span className="kpi-ic tone-teal" aria-hidden="true"><Icon name="sparkle" /></span><div><p className="kpi-label">New in 30 days</p><p className="kpi-value num">{kpi.fresh}</p></div></article>
        <article className="kpi kpi-mini"><span className="kpi-ic tone-danger" aria-hidden="true"><Icon name="receipt" /></span><div><p className="kpi-label">Payment due</p><p className="kpi-value num">{money(dueSum)}<small> · {kpi.due.length}</small></p></div></article>
      </section>

      <section className="panel" aria-labelledby="cl-h">
        <div className="panel-head wrap">
          <h2 id="cl-h" className="sr-only">Client list</h2>
          <div className="search-field">
            <Icon name="search" />
            <label htmlFor="cl-q" className="sr-only">Search clients</label>
            <input ref={inputRef} id="cl-q" type="search" placeholder="Search by name or phone" value={prefs.clientQuery} autoComplete="off" onChange={(e) => ui.setPref('clientQuery', e.target.value)} />
          </div>
          <div className="panel-tools">
            <SegTabs
              size="sm"
              label="Filter clients"
              value={prefs.clientFilter}
              onChange={(v) => ui.setPref('clientFilter', v)}
              options={[
                { value: 'all', label: 'All' },
                { value: 'regular', label: 'Regulars' },
                { value: 'new', label: 'New' },
                { value: 'due', label: 'Payment due', count: kpi.due.length || undefined },
              ]}
            />
            <Select
              id="cl-sort"
              ariaLabel="Sort clients"
              size="sm"
              icon="sort"
              value={prefs.clientSort}
              onChange={(v) => ui.setPref('clientSort', v)}
              options={[
                { value: 'recent', label: 'Recent visit' },
                { value: 'name', label: 'Name A–Z' },
                { value: 'spend', label: 'Top spend' },
                { value: 'visits', label: 'Most visits' },
              ]}
              minWidth={180}
              align="end"
            />
          </div>
        </div>
        <p className="result-count" id="cl-count" aria-live="polite">
          {query ? `${plural(shown.length, 'client')} found` : plural(shown.length, 'client')}
        </p>

        {shown.length ? (
          <div className="ctable">
            <div className="ctable-cols" aria-hidden="true"><span>Client</span><span>Visits</span><span>Last visit</span><span>Usually</span><span className="r">Spent</span><span /></div>
            <ul className="client-list" id="cl-list" role="list">
              {shown.map(({ c, st }) => (
                <li key={c.id}>
                  <button type="button" className="client-row" data-action="open-client" onClick={() => A.openClient(c.id)}>
                    <span className="cr-main">
                      <Avatar name={c.name} />
                      <span className="cr-text">
                        <strong>{c.name}{st.visits >= 3 && <Icon name="star" className="cr-star" title="Regular" />}</strong>
                        <span className="sub num">{c.phone || 'No phone'}</span>
                      </span>
                    </span>
                    <span className="cr-visits"><b className="num">{st.visits}</b><span className="sub"> {st.visits === 1 ? 'visit' : 'visits'}</span></span>
                    <span className="cr-last">{st.last ? relDay(st.last) : <span className="tag tag-new">New client</span>}{st.upcoming.length > 0 && <span className="sub">Next: {relDay(st.upcoming[0].date)}</span>}</span>
                    <span className="cr-fav">{st.fav ? q.svc(st.fav)?.name : <span className="muted">—</span>}</span>
                    <span className="cr-amt num">{money(st.spent)}{st.due > 0 && <span className="due">{money(st.due)} due</span>}</span>
                    <Icon name="right" className="cr-go" />
                  </button>
                </li>
              ))}
            </ul>
          </div>
        ) : (
          <Empty
            icon="users"
            title={query ? `No client matches “${prefs.clientQuery}”` : 'No clients in this view'}
            action={query ? <button type="button" className="btn btn-secondary" data-action="add-client" onClick={() => A.addClient({ query: prefs.clientQuery })}><Icon name="plus" />Add as a new client</button> : null}
          />
        )}
      </section>
    </>
  );
}
