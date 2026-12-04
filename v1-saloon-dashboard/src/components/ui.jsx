import { useId } from 'react';
import Icon from './Icon.jsx';
import { initials } from '../lib/format.js';
import { clientHue } from '../lib/queries.js';

/** Initials on a soft tint of the person's colour. Pass `hue` for staff; clients get one from their name. */
export function Avatar({ name, hue, size = 'md', ring, status, className = '' }) {
  const c = hue || clientHue(name);
  return (
    <span className={`avatar av-${size} ${ring ? 'has-ring' : ''} ${className}`} style={{ '--hue': c }} aria-hidden="true">
      {initials(name)}
      {status && <span className={`av-status is-${status}`} />}
    </span>
  );
}

export function AvatarStack({ people, max = 4, size = 'sm' }) {
  const shown = people.slice(0, max);
  const more = people.length - shown.length;
  return (
    <span className="av-stack" aria-hidden="true">
      {shown.map((p) => <Avatar key={p.id || p.name} name={p.name} hue={p.hue} size={size} status={p.status} />)}
      {more > 0 && <span className={`avatar av-${size} av-more`}>+{more}</span>}
    </span>
  );
}

/** Status badge. `st` comes from queries.statusOf; set `detail` to append its detail text. */
export function Pill({ st, detail = false, size }) {
  return (
    <span className={`pill pill-${st.cls} ${size === 'sm' ? 'pill-sm' : ''}`}>
      <i aria-hidden="true" />
      {detail ? st.text : st.label}
    </span>
  );
}

export function StateDot({ state, children }) {
  return <span className={`state is-${state}`}><span className="dot" aria-hidden="true" />{children}</span>;
}

export function Kbd({ children }) {
  return <kbd className="kbd" aria-hidden="true">{children}</kbd>;
}

export function PageHead({ eyebrow, title, sub, actions, children }) {
  return (
    <header className="page-head">
      <div className="page-title">
        {eyebrow && <div className="eyebrow">{eyebrow}</div>}
        <h1 tabIndex={-1}>{title}</h1>
        {sub && <p className="page-sub">{sub}</p>}
      </div>
      {actions && <div className="page-actions">{actions}</div>}
      {children}
    </header>
  );
}

/** Label + control + hint + error, wired with ids for screen readers. */
export function Field({ label, htmlFor, hint, hintId, error, optional, children, className = '', as = 'div', labelId }) {
  const Tag = as;
  return (
    <Tag className={`field ${error ? 'has-error' : ''} ${className}`}>
      {as === 'fieldset'
        ? <legend id={labelId}>{label}{optional && <span className="opt"> (optional)</span>}</legend>
        : <label htmlFor={htmlFor} id={labelId}>{label}{optional && <span className="opt"> (optional)</span>}</label>}
      {children}
      {hint && !error && <p className="hint" id={hintId}>{hint}</p>}
      {error && <p className="error" id={`${htmlFor || labelId}-err`} role="alert"><Icon name="alert" />{error}</p>}
    </Tag>
  );
}

/** Segmented filter buttons. options: [{ value, label, count }] */
export function SegTabs({ value, onChange, options, label, size }) {
  return (
    <div className={`seg-tabs ${size === 'sm' ? 'seg-sm' : ''}`} role="group" aria-label={label}>
      {options.map((o) => (
        <button
          type="button"
          key={o.value}
          aria-pressed={value === o.value}
          data-tab={o.value}
          onClick={() => onChange(o.value)}
        >
          {o.icon && <Icon name={o.icon} />}
          <span>{o.label}</span>
          {o.count != null && <span className="seg-count num">{o.count}</span>}
        </button>
      ))}
    </div>
  );
}

export function Switch({ checked, onChange, label, srLabel }) {
  const id = useId();
  return (
    <button type="button" role="switch" aria-checked={checked} className="switch" onClick={() => onChange(!checked)} id={id}>
      <span className="switch-track" aria-hidden="true"><span className="switch-thumb" /></span>
      {label && <span className="switch-label">{label}</span>}
      {srLabel && <span className="sr-only"> {srLabel}</span>}
    </button>
  );
}

export function Empty({ icon = 'cal', title, children, action, small }) {
  return (
    <div className={`empty ${small ? 'small' : ''}`}>
      {!small && <span className="empty-ic"><Icon name={icon} /></span>}
      {title && <p className="empty-title">{title}</p>}
      {children && <p className="empty-text">{children}</p>}
      {action}
    </div>
  );
}

export function Progress({ value, tone = 'navy', label, size }) {
  const pct = Math.round(Math.max(0, Math.min(1, value)) * 100);
  return (
    <span
      className={`progress tone-${tone} ${size === 'sm' ? 'progress-sm' : ''}`}
      role="progressbar"
      aria-valuenow={pct}
      aria-valuemin={0}
      aria-valuemax={100}
      aria-label={label}
    >
      <span style={{ width: `${pct}%` }} />
    </span>
  );
}
