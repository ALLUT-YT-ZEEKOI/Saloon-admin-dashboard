/* Date, time and money helpers. Dates are 'YYYY-MM-DD' keys; times are minutes from midnight. */

export const pad = (n) => String(n).padStart(2, '0');
export const WD = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
export const MO = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

export const dateKey = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
export const parseKey = (k) => { const [y, m, d] = k.split('-').map(Number); return new Date(y, m - 1, d); };
export const addDays = (k, n) => { const d = parseKey(k); d.setDate(d.getDate() + n); return dateKey(d); };
export const today = () => dateKey(new Date());
export const nowMin = () => { const d = new Date(); return d.getHours() * 60 + d.getMinutes(); };
export const atMs = (k, m) => { const d = parseKey(k); d.setMinutes(m); return d.getTime(); };
export const minOfMs = (ms) => { const d = new Date(ms); return d.getHours() * 60 + d.getMinutes(); };
export const ceilTo = (m, step) => Math.ceil(m / step) * step;
export const minsAgo = (ms) => Math.max(0, Math.floor((Date.now() - ms) / 60000));

export function fmtTime(m) {
  m = ((Math.round(m) % 1440) + 1440) % 1440;
  const h = Math.floor(m / 60), mm = m % 60;
  return `${h % 12 || 12}:${pad(mm)} ${h >= 12 ? 'PM' : 'AM'}`;
}
/** "9 AM", "12 PM" — for calendar axes. */
export function fmtHour(m) {
  const h = Math.floor((((m % 1440) + 1440) % 1440) / 60);
  return `${h % 12 || 12} ${h >= 12 ? 'PM' : 'AM'}`;
}
export const toHHMM = (m) => `${pad(Math.floor(m / 60))}:${pad(m % 60)}`;
export const fromHHMM = (s) => { const [h, m] = s.split(':').map(Number); return h * 60 + m; };
export const fmtDateLong = (k) => { const d = parseKey(k); return `${WD[d.getDay()]}, ${d.getDate()} ${MO[d.getMonth()]}`; };
export const fmtDateShort = (k) => { const d = parseKey(k); return `${WD[d.getDay()].slice(0, 3)}, ${d.getDate()} ${MO[d.getMonth()].slice(0, 3)}`; };
export const fmtDateYear = (k) => { const d = parseKey(k); return `${d.getDate()} ${MO[d.getMonth()].slice(0, 3)} ${d.getFullYear()}`; };
export const fmtDateFull = (k) => { const d = parseKey(k); return `${WD[d.getDay()]}, ${d.getDate()} ${MO[d.getMonth()]} ${d.getFullYear()}`; };

export function relDay(k) {
  const t = today();
  if (k === t) return 'Today';
  if (k === addDays(t, 1)) return 'Tomorrow';
  if (k === addDays(t, -1)) return 'Yesterday';
  return fmtDateShort(k);
}
export const fmtStamp = (ms) => `${relDay(dateKey(new Date(ms)))}, ${fmtTime(minOfMs(ms))}`;
export const mins = (m) => (m < 60 ? `${m} min` : `${Math.floor(m / 60)} hr${m % 60 ? ` ${m % 60} min` : ''}`);

const inr = new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', minimumFractionDigits: 0, maximumFractionDigits: 0 });
export const money = (v) => inr.format(v || 0);
const compact = new Intl.NumberFormat('en-IN', { notation: 'compact', maximumFractionDigits: 1 });
export const moneyShort = (v) => `₹${compact.format(v || 0)}`;

export const uid = (p) => `${p}-${Math.random().toString(36).slice(2, 8)}${Date.now().toString(36).slice(-4)}`;
export const initials = (name) => String(name || '?').split(/\s+/).filter(Boolean).slice(0, 2).map((w) => w[0]).join('').toUpperCase();
export const plural = (n, w) => `${n} ${w}${n === 1 ? '' : 's'}`;
export const digits = (s) => String(s || '').replace(/\D/g, '');
export const firstName = (name) => String(name || '').split(' ')[0];

export function greeting() {
  const h = new Date().getHours();
  if (h < 5) return 'Working late';
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}
