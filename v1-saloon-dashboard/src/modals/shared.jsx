import Icon from '../components/Icon.jsx';
import { Avatar } from '../components/ui.jsx';
import { METHODS, METHOD_ICON } from '../lib/constants.js';
import { mins, money } from '../lib/format.js';

/** Grouped service options for <Select>, with price and duration on the right. */
export const serviceOptions = (services, exclude = []) => services
  .filter((s) => !exclude.includes(s.id))
  .map((s) => ({ value: s.id, label: s.name, group: s.cat, meta: money(s.price), sub: mins(s.dur) }));

export function SvcInfo({ s }) {
  if (!s) return null;
  return (
    <div className="svc-info" aria-live="polite">
      <span><Icon name="cash" /><small>Price</small><strong className="num">{money(s.price)}</strong></span>
      <span><Icon name="clock" /><small>Duration</small><strong>{mins(s.dur)}</strong></span>
      <span><Icon name="sparkle" /><small>Category</small><strong>{s.cat}</strong></span>
    </div>
  );
}

export function Who({ name, sub, hue, size = 'lg', children, extra }) {
  return (
    <div className="who">
      <Avatar name={name} hue={hue} size={size} />
      <div className="who-main">
        <strong className="who-name">{name}</strong>
        {sub && <span className="who-sub">{sub}</span>}
        {extra}
      </div>
      {children}
    </div>
  );
}

/** Cash / UPI / Card as large radio tiles. */
export function MethodPicker({ value, onChange, error, name = 'pay-method' }) {
  return (
    <fieldset className={`field methods ${error ? 'has-error' : ''}`}>
      <legend>Payment method</legend>
      <div className="method-tiles">
        {METHODS.map((m) => (
          <label key={m} className="method-tile">
            <input
              type="radio"
              id={`pm-${m}`}
              name={name}
              value={m}
              checked={value === m}
              onChange={() => onChange(m)}
              aria-describedby={error ? 'pm-err' : undefined}
            />
            <span className="mt-body">
              <span className="mt-ic"><Icon name={METHOD_ICON[m]} /></span>
              <span className="mt-label">{m}</span>
              <span className="mt-check" aria-hidden="true"><Icon name="check" /></span>
            </span>
          </label>
        ))}
      </div>
      {error && <p className="error" id="pm-err" role="alert"><Icon name="alert" />{error}</p>}
    </fieldset>
  );
}

export function TotalRow({ label = 'Total', amount, sub }) {
  return (
    <div className="total-row">
      <span>{label}{sub && <small>{sub}</small>}</span>
      <strong className="num">{money(amount)}</strong>
    </div>
  );
}
