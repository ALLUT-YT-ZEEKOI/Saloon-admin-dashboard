import { useEffect, useRef } from 'react';
import Icon from './Icon.jsx';
import Logo from './Logo.jsx';
import { Kbd } from './ui.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUI, useUIApi } from '../store/UIProvider.jsx';
import { useActions } from '../store/useActions.js';
import { NAV, SALON } from '../lib/constants.js';
import { shopStatus } from '../lib/queries.js';
import { fmtDateLong, today } from '../lib/format.js';

/** Live counts beside the menu items. */
function useBadges() {
  const { q, data } = useStore();
  const T = today();
  const states = q.team.map(q.staffNow);
  const onDuty = states.filter((s) => s.state !== 'off').length;
  const free = states.filter((s) => s.state === 'free').length;
  return {
    today: { n: q.waitingQueue().length, tone: 'amber', sr: 'waiting' },
    appointments: { n: q.visitsOn(T).filter((v) => v.status === 'booked').length, tone: '', sr: 'still booked today' },
    clients: { n: 0 },
    staff: { n: onDuty ? `${free}/${onDuty}` : 0, tone: 'ok', sr: 'stylists free' },
    billing: { n: q.unpaidBills().length, tone: 'danger', sr: 'unpaid bills' },
    services: { n: 0 },
  };
}

function Brand({ small }) {
  return (
    <div className={`brand ${small ? 'brand-sm' : ''}`}>
      <span className="brand-logo" aria-hidden="true"><Logo /></span>
      <span className="brand-text">
        <span className="brand-mark">Vee One</span>
        <span className="brand-sub">Salon Management</span>
      </span>
    </div>
  );
}

export function OpenPill() {
  const s = shopStatus();
  return <span className={`open-pill ${s.open ? 'is-open' : 'is-closed'}`}><span className="dot" aria-hidden="true" />{s.text}</span>;
}

export function Sidebar({ open = false, onClose = () => {} }) {
  const { route } = useUI();
  const ui = useUIApi();
  const A = useActions();
  const badges = useBadges();
  const ref = useRef(null);

  // Phone / tablet drawer: focus the current page on open, close on Escape.
  useEffect(() => {
    if (!open) return undefined;
    const el = ref.current;
    (el?.querySelector('.side-nav a.active') || el?.querySelector('.side-nav a'))?.focus({ preventScroll: true });
    const onKey = (e) => { if (e.key === 'Escape') { e.preventDefault(); onClose(); } };
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [open, onClose]);

  const act = (fn) => () => { onClose(); fn(); };

  return (
    <aside ref={ref} id="app-menu" className={`sidebar ${open ? 'is-open' : ''}`} aria-label="Menu">
      <div className="side-top">
        <Brand />
        <button type="button" className="side-close" onClick={onClose} aria-label="Close menu"><Icon name="x" /></button>
      </div>
      <div className="salon-card">
        <span className="salon-ic" aria-hidden="true"><Icon name="pin" /></span>
        <span className="salon-text">
          <span className="salon-name">{SALON.name}</span>
          <span className="salon-place">{SALON.region}</span>
        </span>
      </div>

      <p className="nav-group">Menu</p>
      <nav className="side-nav" aria-label="Main">
        {NAV.map((n, i) => {
          const b = badges[n.route];
          return (
            <a key={n.route} href={`#${n.route}`} data-route={n.route} className={route === n.route ? 'active' : ''} aria-current={route === n.route ? 'page' : undefined} onClick={onClose}>
              <Icon name={n.icon} />
              <span className="nav-text">{n.label}</span>
              {b.n ? <span className={`nav-badge tone-${b.tone}`}>{b.n}<span className="sr-only"> {b.sr}</span></span> : <span className="nav-key" aria-hidden="true">{i + 1}</span>}
            </a>
          );
        })}
      </nav>

      <p className="nav-group">Quick actions</p>
      <div className="side-quick">
        <button type="button" onClick={act(() => A.walkIn())}><Icon name="userPlus" />Add walk-in<Kbd>W</Kbd></button>
        <button type="button" onClick={act(() => A.book())}><Icon name="calPlus" />Book appointment<Kbd>B</Kbd></button>
        <button type="button" data-action="help" onClick={act(() => ui.openModal('help'))}><Icon name="info" />How it works</button>
      </div>

      <div className="side-hours">
        <div className="hours-card">
          <OpenPill />
          <p><Icon name="clock" />{SALON.hours}</p>
        </div>
      </div>

      <div className="side-foot">
        <div className="profile">
          <span className="avatar av-md av-brand" aria-hidden="true">FD</span>
          <span className="profile-text"><strong>Front desk</strong><small>Owner access</small></span>
        </div>
        <button type="button" className="side-reset" data-action="reset" onClick={act(A.confirmReset)} title="Reset demo data">
          <Icon name="refresh" /><span>Reset demo data</span>
        </button>
      </div>
    </aside>
  );
}

export function Topbar({ onMenu, menuOpen }) {
  const s = shopStatus();
  const { route } = useUI();
  const ui = useUIApi();
  const search = () => {
    if (route !== 'clients') ui.navigate('clients', { keepSearchFocus: true });
    setTimeout(() => document.getElementById('cl-q')?.focus(), 80);
  };
  return (
    <header className="topbar">
      <button type="button" className="top-btn top-menu" onClick={onMenu} aria-label="Open menu" aria-expanded={menuOpen} aria-controls="app-menu"><Icon name="menu" /></button>
      <Brand small />
      <div className="topbar-right">
        <span className={`open-dot ${s.open ? 'is-open' : 'is-closed'}`}><span className="dot" aria-hidden="true" />{s.short}</span>
        <button type="button" className="top-btn" onClick={search} aria-label="Search clients"><Icon name="search" /></button>
        <button type="button" className="top-btn top-add" data-action="quick-add" onClick={() => ui.openModal('quick', {}, { root: true })} aria-label="Add new: walk-in, appointment or client"><Icon name="plus" /></button>
      </div>
    </header>
  );
}

export function Deskbar() {
  const { route, prefs } = useUI();
  const ui = useUIApi();
  const inputRef = useRef(null);

  // "/" focuses search on desktop.
  useEffect(() => {
    const onKey = (e) => {
      if (e.key !== '/' || e.ctrlKey || e.metaKey || e.altKey) return;
      if (document.body.classList.contains('modal-open')) return;
      if (e.target.closest?.('input, select, textarea, [contenteditable="true"]')) return;
      if (!window.matchMedia('(min-width: 960px)').matches) return;
      e.preventDefault();
      inputRef.current?.focus();
    };
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, []);

  const onSearch = (v) => {
    ui.setPref('clientQuery', v);
    if (route !== 'clients' && v.trim()) ui.navigate('clients', { keepSearchFocus: true });
  };

  return (
    <header className="deskbar">
      <div className="desk-search">
        <Icon name="search" />
        <label htmlFor="top-search" className="sr-only">Search clients</label>
        <input ref={inputRef} id="top-search" type="search" placeholder="Search clients by name or phone…" autoComplete="off" value={prefs.clientQuery} onChange={(e) => onSearch(e.target.value)} />
        <Kbd>/</Kbd>
      </div>
      <div className="desk-right">
        <span className="desk-date"><Icon name="cal" />{fmtDateLong(today())}</span>
        <OpenPill />
        <button type="button" className="desk-help" data-action="help" onClick={() => ui.openModal('help')} title="How it works"><Icon name="info" /><span>Help</span></button>
        <span className="desk-divider" aria-hidden="true" />
        <div className="profile">
          <span className="avatar av-sm av-brand" aria-hidden="true">FD</span>
          <span className="profile-text"><strong>Front desk</strong><small>{SALON.short}</small></span>
        </div>
      </div>
    </header>
  );
}

export function BottomNav() {
  const { route } = useUI();
  const badges = useBadges();
  return (
    <nav className="bottom-nav" aria-label="Main">
      {NAV.filter((n) => !n.desktopOnly).map((n) => {
        const b = badges[n.route];
        const show = (n.route === 'today' || n.route === 'billing') && b.n;
        return (
          <a key={n.route} href={`#${n.route}`} data-route={n.route} className={route === n.route ? 'active' : ''} aria-current={route === n.route ? 'page' : undefined}>
            <span className="bn-ic">
              <Icon name={n.icon} />
              {show ? <span className={`bn-badge tone-${b.tone}`}>{b.n}<span className="sr-only"> {b.sr}</span></span> : null}
            </span>
            <span className="bn-label">{n.label}</span>
          </a>
        );
      })}
    </nav>
  );
}

export function Toasts() {
  const { toasts, announcement } = useUI();
  const ui = useUIApi();
  return (
    <>
      <div className="toasts" role="status" aria-live="polite">
        {toasts.map((t) => (
          <div key={t.id} className={`toast tone-${t.tone}`}>
            <span className="toast-ic" aria-hidden="true"><Icon name={t.tone === 'warn' ? 'info' : 'check'} /></span>
            <span className="toast-msg">{t.msg}</span>
            {t.action && <button type="button" className="toast-btn" onClick={() => { ui.dismissToast(t.id); t.action.fn(); }}>{t.action.label}</button>}
            <button type="button" className="toast-x" aria-label="Dismiss" onClick={() => ui.dismissToast(t.id)}><Icon name="x" /></button>
          </div>
        ))}
      </div>
      <div className="sr-only" aria-live="polite">{announcement}</div>
    </>
  );
}
