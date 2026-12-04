import { useCallback, useRef, useState } from 'react';
import Popover from './Popover.jsx';
import Calendar from './Calendar.jsx';
import Icon from './Icon.jsx';
import { relDay, fmtDateShort, fmtDateLong } from '../lib/format.js';

/** A date field that opens a calendar pop-over. */
export default function DatePicker({ id, value, onChange, min, marks, labelledBy, ariaLabel, describedBy, size, className = '', variant }) {
  const btnRef = useRef(null);
  const [open, setOpen] = useState(false);
  const close = useCallback((focus = true) => {
    setOpen(false);
    if (focus) btnRef.current?.focus({ preventScroll: true });
  }, []);
  const rel = relDay(value);
  const text = variant === 'title'
    ? fmtDateLong(value)
    : rel === fmtDateShort(value) ? fmtDateShort(value) : `${rel} · ${fmtDateShort(value)}`;

  return (
    <>
      <button
        ref={btnRef}
        id={id}
        type="button"
        className={`select-btn date-btn ${size === 'sm' ? 'select-sm' : ''} ${open ? 'is-open' : ''} ${className}`}
        aria-haspopup="dialog"
        aria-expanded={open}
        aria-labelledby={labelledBy ? `${labelledBy} ${id}` : undefined}
        aria-label={!labelledBy ? ariaLabel : undefined}
        aria-describedby={describedBy}
        data-value={value}
        onClick={() => setOpen((o) => !o)}
        onKeyDown={(e) => { if (e.key === 'ArrowDown') { e.preventDefault(); setOpen(true); } }}
      >
        <Icon name="cal" className="select-lead" />
        <span className="select-value"><span className="sel-label">{text}</span></span>
        <Icon name="down" className="select-chev" />
      </button>
      <Popover anchorRef={btnRef} open={open} onClose={close} matchWidth={false} minWidth={292} className="date-pop" role="dialog" aria-label="Choose a date" maxHeight={420}>
        <Calendar value={value} min={min} marks={marks} autoFocus onChange={(k) => { onChange(k); close(true); }} />
      </Popover>
    </>
  );
}
