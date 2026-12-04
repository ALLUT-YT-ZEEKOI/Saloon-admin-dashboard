import { useCallback, useEffect, useRef, useState } from 'react';
import { BottomNav, Deskbar, Sidebar, Toasts, Topbar } from './components/Shell.jsx';
import ModalHost from './modals/ModalHost.jsx';
import TodayView from './views/TodayView.jsx';
import AppointmentsView from './views/AppointmentsView.jsx';
import ClientsView from './views/ClientsView.jsx';
import StaffView from './views/StaffView.jsx';
import BillingView from './views/BillingView.jsx';
import ServicesView from './views/ServicesView.jsx';
import { useUI, useUIApi } from './store/UIProvider.jsx';
import { useActions } from './store/useActions.js';
import { ROUTES } from './lib/constants.js';

const VIEWS = { today: TodayView, appointments: AppointmentsView, clients: ClientsView, staff: StaffView, billing: BillingView, services: ServicesView };
const TITLES = { today: 'Today', appointments: 'Appointments', clients: 'Clients', staff: 'Staff', billing: 'Billing', services: 'Services & prices' };

/** Counter shortcuts: W walk-in, B book, 1–5 switch screens ("/" lives in the search bar). */
function useShortcuts() {
  const A = useActions();
  const ui = useUIApi();
  const { route, prefs } = useUI();
  const ctx = useRef({ route, prefs });
  ctx.current = { route, prefs };
  useEffect(() => {
    const onKey = (e) => {
      if (e.ctrlKey || e.metaKey || e.altKey || e.repeat) return;
      if (document.body.classList.contains('modal-open')) return;
      if (e.target.closest?.('input, select, textarea, [contenteditable="true"], [role="listbox"], .popover')) return;
      const k = e.key.toLowerCase();
      if (k === 'w') { e.preventDefault(); A.walkIn(); }
      else if (k === 'b') { e.preventDefault(); A.book({ date: ctx.current.route === 'appointments' ? ctx.current.prefs.apptDate : undefined }); }
      else if (k === '/' && !window.matchMedia('(min-width: 960px)').matches) {
        e.preventDefault();
        if (ctx.current.route !== 'clients') ui.navigate('clients');
        setTimeout(() => document.getElementById('cl-q')?.focus(), 60);
      } else if (/^[1-6]$/.test(k)) { e.preventDefault(); ui.navigate(ROUTES[+k - 1]); }
    };
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [A, ui]);
}

export default function App() {
  const { route } = useUI();
  const ui = useUIApi();
  const first = useRef(true);
  const View = VIEWS[route];
  const [menu, setMenu] = useState(false);
  const closeMenu = useCallback(() => {
    setMenu(false);
    document.querySelector('.top-menu')?.focus({ preventScroll: true });
  }, []);
  useShortcuts();

  // The drawer closes on any page change and locks the page behind it while open.
  useEffect(() => { setMenu(false); }, [route]);
  useEffect(() => {
    document.body.classList.toggle('menu-open', menu);
    return () => document.body.classList.remove('menu-open');
  }, [menu]);

  useEffect(() => {
    document.title = `${TITLES[route]} · Vee One · Vishnu's Unisex Beauty Salon`;
    if (first.current) { first.current = false; return; }
    if (ui.takeSearchFocus()) return;
    document.querySelector('#view h1')?.focus({ preventScroll: true });
  }, [route, ui]);

  const skip = (e) => {
    e.preventDefault();
    document.getElementById('view')?.focus();
  };

  return (
    <>
      <a className="skip-link" href="#view" onClick={skip}>Skip to content</a>
      <div className="app">
        <Sidebar open={menu} onClose={closeMenu} />
        <div className="side-scrim" hidden={!menu} onClick={closeMenu} aria-hidden="true" />
        <div className="main-col">
          <Topbar onMenu={() => setMenu(true)} menuOpen={menu} />
          <Deskbar />
          <main id="view" tabIndex={-1} key={route} className={`view view-${route}`}>
            <View />
          </main>
        </div>
        <BottomNav />
      </div>
      <ModalHost />
      <Toasts />
    </>
  );
}
