import { useCallback, useEffect, useId, useMemo, useRef, useState } from 'react';
import Popover from './Popover.jsx';
import Icon from './Icon.jsx';
import { Avatar } from './ui.jsx';

/**
 * Custom dropdown (ARIA listbox). options: [{ value, label, sub, meta, group, disabled, avatar, dot, icon }]
 * Keyboard: ↑ ↓ Home End to move, Enter to choose, Esc to close, type to jump (or to filter when searchable).
 */
export default function Select({
  id, value, onChange, options, placeholder = 'Select…', searchable = false, searchPlaceholder = 'Search…',
  invalid, describedBy, labelledBy, ariaLabel, className = '', size, icon, align = 'start', minWidth = 0,
  renderValue, disabled, emptyText = 'No matches',
}) {
  const autoId = useId();
  const btnId = id || `sel${autoId}`;
  const listId = `${btnId}-list`;
  const btnRef = useRef(null);
  const listRef = useRef(null);
  const searchRef = useRef(null);
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [active, setActive] = useState(-1);
  const typed = useRef({ s: '', t: 0 });

  const shown = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return options;
    return options.filter((o) => `${o.label} ${o.sub || ''} ${o.group || ''}`.toLowerCase().includes(q));
  }, [options, query]);
  const selected = options.find((o) => o.value === value);

  const firstEnabled = (list, from = 0, dir = 1) => {
    for (let i = from; i >= 0 && i < list.length; i += dir) if (!list[i].disabled) return i;
    return -1;
  };

  const openMenu = () => {
    if (disabled) return;
    setQuery('');
    const i = options.findIndex((o) => o.value === value);
    setActive(i >= 0 ? i : firstEnabled(options));
    setOpen(true);
  };
  const close = useCallback((focus = true) => {
    setOpen(false);
    if (focus) btnRef.current?.focus({ preventScroll: true });
  }, []);
  const choose = (o) => {
    if (!o || o.disabled) return;
    onChange(o.value, o);
    close(true);
  };

  // Move focus into the panel once it opens.
  useEffect(() => {
    if (!open) return;
    const t = requestAnimationFrame(() => (searchable ? searchRef.current : listRef.current)?.focus({ preventScroll: true }));
    return () => cancelAnimationFrame(t);
  }, [open, searchable]);

  // Keep the active option in view.
  useEffect(() => {
    if (!open || active < 0) return;
    listRef.current?.querySelector(`[data-index="${active}"]`)?.scrollIntoView({ block: 'nearest' });
  }, [active, open]);

  // Filtering resets the highlight to the first match.
  useEffect(() => { if (open && query) setActive(firstEnabled(shown)); }, [query]); // eslint-disable-line react-hooks/exhaustive-deps

  const onListKey = (e) => {
    const n = shown.length;
    if (!n) return;
    if (e.key === 'ArrowDown') { e.preventDefault(); const i = firstEnabled(shown, active + 1); if (i >= 0) setActive(i); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); const i = firstEnabled(shown, active - 1, -1); if (i >= 0) setActive(i); }
    else if (e.key === 'Home') { e.preventDefault(); setActive(firstEnabled(shown)); }
    else if (e.key === 'End') { e.preventDefault(); setActive(firstEnabled(shown, n - 1, -1)); }
    else if (e.key === 'Enter' || (e.key === ' ' && !searchable)) { e.preventDefault(); choose(shown[active]); }
    else if (!searchable && e.key.length === 1 && /\S/.test(e.key)) {
      const now = Date.now();
      typed.current = { s: (now - typed.current.t < 700 ? typed.current.s : '') + e.key.toLowerCase(), t: now };
      const i = shown.findIndex((o) => !o.disabled && o.label.toLowerCase().startsWith(typed.current.s));
      if (i >= 0) setActive(i);
    }
  };

  const onBtnKey = (e) => {
    if (['ArrowDown', 'ArrowUp', 'Enter', ' '].includes(e.key)) { e.preventDefault(); openMenu(); }
  };

  const optionView = (o) => (
    <>
      {o.avatar && <Avatar name={o.avatar.name} hue={o.avatar.hue} size="xs" status={o.avatar.status} />}
      {o.dot && <span className="sel-dot" style={{ background: o.dot }} aria-hidden="true" />}
      {o.icon && <Icon name={o.icon} className="sel-ic" />}
      <span className="sel-text">
        <span className="sel-label">{o.label}</span>
        {o.sub && <span className="sel-sub">{o.sub}</span>}
      </span>
      {o.meta && <span className="sel-meta num">{o.meta}</span>}
    </>
  );

  let lastGroup = null;
  return (
    <>
      <button
        ref={btnRef}
        id={btnId}
        type="button"
        className={`select-btn ${size === 'sm' ? 'select-sm' : ''} ${open ? 'is-open' : ''} ${!selected ? 'is-placeholder' : ''} ${className}`}
        aria-haspopup="listbox"
        aria-expanded={open}
        aria-controls={open ? listId : undefined}
        aria-invalid={invalid || undefined}
        aria-describedby={describedBy}
        aria-labelledby={labelledBy ? `${labelledBy} ${btnId}` : undefined}
        aria-label={!labelledBy ? ariaLabel : undefined}
        data-value={value ?? ''}
        disabled={disabled}
        onClick={() => (open ? close() : openMenu())}
        onKeyDown={onBtnKey}
      >
        {icon && <Icon name={icon} className="select-lead" />}
        <span className="select-value">
          {selected ? (renderValue ? renderValue(selected) : optionView(selected)) : <span className="select-ph">{placeholder}</span>}
        </span>
        <Icon name="down" className="select-chev" />
      </button>
      <Popover anchorRef={btnRef} open={open} onClose={close} className="sel-pop" minWidth={minWidth} align={align}>
        {searchable && (
          <div className="sel-search">
            <Icon name="search" />
            <input
              ref={searchRef}
              type="text"
              value={query}
              placeholder={searchPlaceholder}
              aria-label={searchPlaceholder}
              aria-controls={listId}
              aria-activedescendant={active >= 0 ? `${listId}-${active}` : undefined}
              onChange={(e) => setQuery(e.target.value)}
              onKeyDown={onListKey}
              autoComplete="off"
            />
          </div>
        )}
        <div
          ref={listRef}
          id={listId}
          role="listbox"
          tabIndex={-1}
          className="sel-list"
          aria-labelledby={labelledBy}
          aria-label={!labelledBy ? ariaLabel : undefined}
          aria-activedescendant={!searchable && active >= 0 ? `${listId}-${active}` : undefined}
          onKeyDown={searchable ? undefined : onListKey}
        >
          {shown.length === 0 && <p className="sel-empty">{emptyText}</p>}
          {shown.map((o, i) => {
            const head = o.group && o.group !== lastGroup ? o.group : null;
            lastGroup = o.group;
            return (
              <div key={o.value} role="presentation">
                {head && <div className="sel-group" role="presentation">{head}</div>}
                <div
                  id={`${listId}-${i}`}
                  role="option"
                  data-index={i}
                  data-value={o.value}
                  aria-selected={o.value === value}
                  aria-disabled={o.disabled || undefined}
                  className={`sel-opt ${i === active ? 'is-active' : ''} ${o.disabled ? 'is-disabled' : ''}`}
                  onPointerMove={() => !o.disabled && active !== i && setActive(i)}
                  onClick={() => choose(o)}
                >
                  {optionView(o)}
                  <Icon name="check" className="sel-check" />
                </div>
              </div>
            );
          })}
        </div>
      </Popover>
    </>
  );
}
