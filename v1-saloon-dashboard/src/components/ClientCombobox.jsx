import { useCallback, useMemo, useRef, useState } from 'react';
import Popover from './Popover.jsx';
import Icon from './Icon.jsx';
import { Avatar } from './ui.jsx';
import { digits, plural } from '../lib/format.js';

/**
 * Client name field with suggestions from saved clients (by name or phone).
 * Choosing a suggestion calls onPick(client); typing a new name is fine too.
 */
export default function ClientCombobox({ id, value, onChange, onPick, clients, statsOf, invalid, describedBy, autoFocus, placeholder = 'Name or phone number' }) {
  const inputRef = useRef(null);
  const wrapRef = useRef(null);
  const [open, setOpen] = useState(false);
  const [active, setActive] = useState(0);
  const listId = `${id}-list`;

  const matches = useMemo(() => {
    const q = value.trim().toLowerCase();
    if (!q) return [];
    const qd = digits(q);
    return clients
      .filter((c) => c.name.toLowerCase().includes(q) || (qd.length >= 3 && digits(c.phone).includes(qd)))
      .sort((a, b) => Number(!a.name.toLowerCase().startsWith(q)) - Number(!b.name.toLowerCase().startsWith(q)) || a.name.localeCompare(b.name))
      .slice(0, 6);
  }, [clients, value]);

  const exact = matches.length === 1 && matches[0].name.toLowerCase() === value.trim().toLowerCase();
  const show = open && matches.length > 0 && !exact;
  const close = useCallback(() => setOpen(false), []);

  const pick = (c) => {
    onPick(c);
    setOpen(false);
    inputRef.current?.focus();
  };

  const onKey = (e) => {
    if (!show) { if (e.key === 'ArrowDown' && matches.length) { setOpen(true); setActive(0); e.preventDefault(); } return; }
    if (e.key === 'ArrowDown') { e.preventDefault(); setActive((a) => (a + 1) % matches.length); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); setActive((a) => (a - 1 + matches.length) % matches.length); }
    else if (e.key === 'Enter') { e.preventDefault(); pick(matches[active]); }
  };

  return (
    <div className="combo" ref={wrapRef}>
      <Icon name="search" className="combo-ic" />
      <input
        ref={inputRef}
        id={id}
        type="text"
        role="combobox"
        aria-autocomplete="list"
        aria-expanded={show}
        aria-controls={show ? listId : undefined}
        aria-activedescendant={show ? `${listId}-${active}` : undefined}
        aria-invalid={invalid || undefined}
        aria-describedby={describedBy}
        autoComplete="off"
        autoCapitalize="words"
        spellCheck={false}
        placeholder={placeholder}
        data-autofocus={autoFocus || undefined}
        value={value}
        onChange={(e) => { onChange(e.target.value); setOpen(true); setActive(0); }}
        onFocus={() => setOpen(true)}
        onBlur={() => setOpen(false)}
        onKeyDown={onKey}
      />
      <Popover anchorRef={wrapRef} open={show} onClose={close} className="combo-pop">
        <div className="sel-group" aria-hidden="true">Saved clients</div>
        <ul id={listId} role="listbox" aria-label="Matching clients" className="sel-list">
          {matches.map((c, i) => {
            const st = statsOf(c);
            return (
              <li
                key={c.id}
                id={`${listId}-${i}`}
                role="option"
                aria-selected={i === active}
                className={`sel-opt ${i === active ? 'is-active' : ''}`}
                onPointerMove={() => setActive(i)}
                onPointerDown={(e) => e.preventDefault()}
                onClick={() => pick(c)}
              >
                <Avatar name={c.name} size="xs" />
                <span className="sel-text">
                  <span className="sel-label">{c.name}</span>
                  <span className="sel-sub num">{c.phone || 'No phone'}</span>
                </span>
                <span className="sel-meta">{st.visits ? plural(st.visits, 'visit') : 'New'}</span>
              </li>
            );
          })}
        </ul>
      </Popover>
    </div>
  );
}
