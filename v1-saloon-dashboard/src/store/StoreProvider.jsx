import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { STORE_KEY, DATA_VERSION } from '../lib/constants.js';
import { seed } from '../lib/seed.js';
import { makeQueries, sumTotal } from '../lib/queries.js';
import { today } from '../lib/format.js';

const StoreCtx = createContext(null);

function load() {
  try {
    const raw = localStorage.getItem(STORE_KEY);
    if (raw) {
      const d = JSON.parse(raw);
      if (d && d.version === DATA_VERSION && Array.isArray(d.visits)) return d;
    }
  } catch { /* corrupt or blocked storage: fall through to fresh demo data */ }
  const fresh = seed();
  persist(fresh);
  return fresh;
}
function persist(d) {
  try { localStorage.setItem(STORE_KEY, JSON.stringify(d)); } catch { /* storage unavailable */ }
}

/**
 * Holds the salon data. `update(fn)` runs fn on a copy, saves it and re-renders;
 * the latest data is also kept in a ref so repeated taps see the saved result at once.
 */
export function StoreProvider({ children }) {
  const [data, setData] = useState(load);
  const ref = useRef(data);
  const [tick, setTick] = useState(0);

  // Keep waiting times and "busy until" labels current.
  useEffect(() => {
    const id = setInterval(() => { if (!document.hidden) setTick((t) => t + 1); }, 30000);
    const onVis = () => { if (!document.hidden) setTick((t) => t + 1); };
    document.addEventListener('visibilitychange', onVis);
    return () => { clearInterval(id); document.removeEventListener('visibilitychange', onVis); };
  }, []);

  // Another tab changed the data.
  useEffect(() => {
    const onStorage = (e) => {
      if (e.key !== STORE_KEY) return;
      const d = load();
      ref.current = d;
      setData(d);
    };
    window.addEventListener('storage', onStorage);
    return () => window.removeEventListener('storage', onStorage);
  }, []);

  const update = useCallback((fn) => {
    const draft = structuredClone(ref.current);
    const result = fn(draft, makeQueries(draft));
    ref.current = draft;
    persist(draft);
    setData(draft);
    return result;
  }, []);

  const reset = useCallback(() => {
    const d = seed();
    ref.current = d;
    persist(d);
    setData(d);
  }, []);

  const get = useCallback(() => ref.current, []);

  // eslint-disable-next-line react-hooks/exhaustive-deps
  const q = useMemo(() => makeQueries(data), [data, tick]);

  // Test/debug hook — lets an automated check read the stored data.
  useEffect(() => {
    window.V1 = {
      get state() { return ref.current; },
      today,
      paidOn: (date) => makeQueries(ref.current).paidOn(date),
      sumTotal,
    };
  }, []);

  const value = useMemo(() => ({ data, q, update, reset, get, tick }), [data, q, update, reset, get, tick]);
  return <StoreCtx.Provider value={value}>{children}</StoreCtx.Provider>;
}

export const useStore = () => useContext(StoreCtx);
