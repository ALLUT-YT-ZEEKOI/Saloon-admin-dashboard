import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { ROUTES } from '../lib/constants.js';
import { today, uid } from '../lib/format.js';

const UIStateCtx = createContext(null);
const UIApiCtx = createContext(null);

const readHash = () => {
  const r = window.location.hash.slice(1);
  return ROUTES.includes(r) ? r : 'today';
};

const initialPrefs = () => ({
  todayTab: 'next',
  apptDate: today(),
  apptStaff: 'all',
  apptView: window.matchMedia?.('(max-width: 639px)').matches ? 'list' : 'calendar',
  clientQuery: '',
  clientFilter: 'all',
  clientSort: 'recent',
  billTab: 'outstanding',
  billRange: 'today',
  guide: (() => { try { return localStorage.getItem('v1-salon-react:guide') !== 'hidden'; } catch { return true; } })(),
});

/**
 * Screen-level state that is not salon data: the route, per-screen preferences,
 * the stack of open pop-ups, toasts, the screen-reader announcer and row highlights.
 */
export function UIProvider({ children }) {
  const [route, setRoute] = useState(readHash);
  const [prefs, setPrefs] = useState(initialPrefs);
  const [modals, setModals] = useState([]);
  const [toasts, setToasts] = useState([]);
  const [flash, setFlashState] = useState({});
  const [announcement, setAnnouncement] = useState('');
  const flashTimer = useRef(0);
  const focusSearch = useRef(false);

  useEffect(() => {
    const onHash = () => {
      const r = readHash();
      setModals([]);
      setRoute((prev) => {
        if (prev !== r) window.scrollTo({ top: 0 });
        return r;
      });
      // The client search belongs to the Clients screen; clear it when leaving.
      if (r !== 'clients') setPrefs((p) => (p.clientQuery ? { ...p, clientQuery: '' } : p));
    };
    window.addEventListener('hashchange', onHash);
    return () => window.removeEventListener('hashchange', onHash);
  }, []);

  const api = useMemo(() => {
    const navigate = (r, { keepSearchFocus = false } = {}) => {
      focusSearch.current = keepSearchFocus;
      if (window.location.hash.slice(1) !== r) window.location.hash = r;
      else { setModals([]); setRoute(r); }
    };
    const setPref = (k, v) => setPrefs((p) => ({ ...p, [k]: typeof v === 'function' ? v(p[k]) : v }));
    const openModal = (type, props = {}, opts = {}) => setModals((s) => {
      const entry = { id: uid('m'), type, props };
      if (opts.root) return [entry];
      if (opts.replace && s.length) return [...s.slice(0, -1), entry];
      return [...s, entry];
    });
    const closeModal = () => setModals([]);
    const backModal = () => setModals((s) => s.slice(0, -1));
    const dismissToast = (id) => setToasts((t) => t.filter((x) => x.id !== id));
    const toast = (msg, { action, tone = 'ok' } = {}) => {
      const id = uid('t');
      setToasts((t) => [...t.slice(-2), { id, msg, action, tone }]);
      setTimeout(() => dismissToast(id), action ? 6000 : 4000);
    };
    const clearToasts = () => setToasts([]);
    const announce = (msg) => {
      setAnnouncement('');
      setTimeout(() => setAnnouncement(msg), 50);
    };
    const setFlash = (f) => {
      if (!f) return;
      clearTimeout(flashTimer.current);
      setFlashState({ ...f, key: Date.now() });
      flashTimer.current = setTimeout(() => setFlashState({}), 1300);
    };
    const resetPrefs = () => setPrefs(initialPrefs());
    const takeSearchFocus = () => { const v = focusSearch.current; focusSearch.current = false; return v; };
    return { navigate, setPref, openModal, closeModal, backModal, toast, dismissToast, clearToasts, announce, setFlash, resetPrefs, takeSearchFocus };
  }, []);

  const state = useMemo(() => ({ route, prefs, modals, toasts, flash, announcement }), [route, prefs, modals, toasts, flash, announcement]);

  return (
    <UIApiCtx.Provider value={api}>
      <UIStateCtx.Provider value={state}>{children}</UIStateCtx.Provider>
    </UIApiCtx.Provider>
  );
}

export const useUI = () => useContext(UIStateCtx);
export const useUIApi = () => useContext(UIApiCtx);
