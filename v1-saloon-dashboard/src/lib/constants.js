export const STORE_KEY = 'v1-salon-react:data';
export const DATA_VERSION = 2;
export const OPEN_MIN = 9 * 60;    // bookings from 9:00 AM
export const CLOSE_MIN = 21 * 60;  // ...and finished by 9:00 PM
export const SLOT_STEP = 15;       // booking grid, minutes
export const METHODS = ['Cash', 'UPI', 'Card'];
export const METHOD_ICON = { Cash: 'cash', UPI: 'upi', Card: 'card' };
export const ROUTES = ['today', 'appointments', 'clients', 'staff', 'billing', 'services'];
export const ACTIVE = ['booked', 'waiting', 'in-service'];

export const SALON = {
  name: "Vishnu's Unisex Beauty Salon",
  short: "Vishnu's Salon",
  place: 'Attingal',
  region: 'Attingal, Kerala',
  hours: 'Mon – Sun · 9:00 AM – 9:00 PM',
};

export const NAV = [
  { route: 'today', label: 'Today', icon: 'home' },
  { route: 'appointments', label: 'Appointments', icon: 'cal' },
  { route: 'clients', label: 'Clients', icon: 'users' },
  { route: 'staff', label: 'Staff', icon: 'scissors' },
  { route: 'billing', label: 'Billing', icon: 'receipt' },
  { route: 'services', label: 'Services & prices', icon: 'tag', desktopOnly: true },
];

export const SERVICE_CATALOG = [
  { id: 's-hcm', name: 'Haircut (Men)',        cat: 'Hair', dur: 30,  price: 200 },
  { id: 's-brd', name: 'Beard trim & styling', cat: 'Hair', dur: 20,  price: 120 },
  { id: 's-hcw', name: 'Haircut (Women)',      cat: 'Hair', dur: 45,  price: 450 },
  { id: 's-kid', name: 'Kids haircut',         cat: 'Hair', dur: 20,  price: 150 },
  { id: 's-spa', name: 'Hair spa',             cat: 'Hair', dur: 60,  price: 900 },
  { id: 's-col', name: 'Hair colour (global)', cat: 'Hair', dur: 90,  price: 1800 },
  { id: 's-ker', name: 'Keratin treatment',    cat: 'Hair', dur: 150, price: 4500 },
  { id: 's-ffa', name: 'Fruit facial',         cat: 'Skin', dur: 45,  price: 700 },
  { id: 's-gfa', name: 'Gold facial',          cat: 'Skin', dur: 60,  price: 1500 },
  { id: 's-cln', name: 'Clean-up',             cat: 'Skin', dur: 30,  price: 500 },
  { id: 's-thr', name: 'Eyebrow threading',    cat: 'Skin', dur: 10,  price: 50 },
  { id: 's-mas', name: 'Head massage',         cat: 'Care', dur: 20,  price: 250 },
  { id: 's-man', name: 'Manicure',             cat: 'Care', dur: 40,  price: 500 },
  { id: 's-ped', name: 'Pedicure',             cat: 'Care', dur: 45,  price: 600 },
];

/** Soft, distinct colours per stylist — used on avatars and the calendar. */
export const STAFF_HUES = {
  'st-raj': '#4F6BD8',
  'st-anj': '#C95C86',
  'st-rah': '#2B9488',
  'st-sne': '#8466D0',
  'st-aru': '#C98432',
};
/** Colours to choose from when adding a staff member. */
export const STAFF_PALETTE = ['#4F6BD8', '#C95C86', '#2B9488', '#8466D0', '#C98432', '#3F8FC4', '#B5543C', '#5E8C3A', '#A0569E', '#56657E'];
export const ROLE_PRESETS = ['Senior stylist', 'Hair stylist', 'Beautician', 'Barber', 'Hair & skin specialist', 'Nail technician', 'Makeup artist', 'Trainee'];
export const SERVICE_CATEGORIES = ['Hair', 'Skin', 'Care', 'Nails', 'Makeup', 'Bridal'];

/** Calm tints for client avatars, picked from the name. */
export const CLIENT_HUES = ['#3D5373', '#5B6F8F', '#4E7A8C', '#7A6A8F', '#8C6E55', '#5F7D6A', '#6E6A8C'];
