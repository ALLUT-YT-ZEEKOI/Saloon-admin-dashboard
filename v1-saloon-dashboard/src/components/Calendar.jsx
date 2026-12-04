import { useEffect, useRef, useState } from 'react';
import Icon from './Icon.jsx';
import { MO, WD, addDays, dateKey, parseKey, today, fmtDateFull } from '../lib/format.js';

/**
 * Month calendar. Arrow keys move by day/week, PageUp/PageDown by month, Home/End to the week's ends.
 * `marks(key)` may return a count to show dots under a day (e.g. bookings).
 */
export default function Calendar({ value, onChange, min, marks, autoFocus = false, compact = false, label = 'Choose a date' }) {
  const T = today();
  const [view, setView] = useState(() => { const d = parseKey(value || T); return { y: d.getFullYear(), m: d.getMonth() }; });
  const [focusKey, setFocusKey] = useState(value || T);
  const gridRef = useRef(null);
  const wantFocus = useRef(autoFocus);

  // Follow the selected date when it changes from outside.
  useEffect(() => {
    if (!value) return;
    const d = parseKey(value);
    setView({ y: d.getFullYear(), m: d.getMonth() });
    setFocusKey(value);
  }, [value]);

  useEffect(() => {
    if (!wantFocus.current) return;
    wantFocus.current = false;
    gridRef.current?.querySelector(`[data-date="${focusKey}"]`)?.focus({ preventScroll: true });
  });

  const first = new Date(view.y, view.m, 1);
  const start = addDays(dateKey(first), -first.getDay());
  const days = Array.from({ length: 42 }, (_, i) => addDays(start, i));
  const rows = parseKey(days[35]).getMonth() === view.m ? 6 : 5;

  const moveMonth = (n) => {
    const d = new Date(view.y, view.m + n, 1);
    setView({ y: d.getFullYear(), m: d.getMonth() });
    const f = parseKey(focusKey);
    const target = new Date(d.getFullYear(), d.getMonth(), Math.min(f.getDate(), new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()));
    setFocusKey(dateKey(target));
  };

  const goTo = (k) => {
    const d = parseKey(k);
    setView({ y: d.getFullYear(), m: d.getMonth() });
    setFocusKey(k);
    wantFocus.current = true;
  };

  const onKey = (e) => {
    const map = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7 };
    if (map[e.key] != null) { e.preventDefault(); goTo(addDays(focusKey, map[e.key])); }
    else if (e.key === 'Home') { e.preventDefault(); goTo(addDays(focusKey, -parseKey(focusKey).getDay())); }
    else if (e.key === 'End') { e.preventDefault(); goTo(addDays(focusKey, 6 - parseKey(focusKey).getDay())); }
    else if (e.key === 'PageUp' || e.key === 'PageDown') {
      e.preventDefault();
      const f = parseKey(focusKey);
      const d = new Date(f.getFullYear(), f.getMonth() + (e.key === 'PageUp' ? -1 : 1), 1);
      d.setDate(Math.min(f.getDate(), new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()));
      goTo(dateKey(d));
    }
  };

  const canPrev = !min || dateKey(new Date(view.y, view.m, 0)) >= min;

  return (
    <div className={`cal ${compact ? 'cal-compact' : ''}`} role="group" aria-label={label}>
      <div className="cal-head">
        <p className="cal-title" aria-live="polite"><strong>{MO[view.m]}</strong> {view.y}</p>
        <div className="cal-nav">
          <button type="button" className="icon-btn sm" onClick={() => moveMonth(-1)} disabled={!canPrev} aria-label="Previous month"><Icon name="left" /></button>
          <button type="button" className="cal-today" onClick={() => { goTo(T); }} disabled={view.y === parseKey(T).getFullYear() && view.m === parseKey(T).getMonth() && focusKey === T}>Today</button>
          <button type="button" className="icon-btn sm" onClick={() => moveMonth(1)} aria-label="Next month"><Icon name="right" /></button>
        </div>
      </div>
      <div className="cal-grid" ref={gridRef} onKeyDown={onKey}>
        {WD.map((w) => <span key={w} className="cal-wd" aria-hidden="true">{w.slice(0, 2)}</span>)}
        {days.slice(0, rows * 7).map((k) => {
          const d = parseKey(k);
          const out = d.getMonth() !== view.m;
          const dis = min && k < min;
          const n = marks ? marks(k) : 0;
          return (
            <button
              key={k}
              type="button"
              data-date={k}
              className={`cal-day ${out ? 'is-out' : ''} ${k === T ? 'is-today' : ''} ${k === value ? 'is-selected' : ''}`}
              tabIndex={k === focusKey ? 0 : -1}
              aria-pressed={k === value}
              aria-current={k === T ? 'date' : undefined}
              aria-label={`${fmtDateFull(k)}${n ? `, ${n} booked` : ''}`}
              disabled={dis}
              onClick={() => { setFocusKey(k); onChange(k); }}
            >
              <span>{d.getDate()}</span>
              {n > 0 && <i className="cal-mark" aria-hidden="true">{Array.from({ length: Math.min(3, Math.ceil(n / 2)) }, (_, j) => <b key={j} />)}</i>}
            </button>
          );
        })}
      </div>
    </div>
  );
}
