/* FindMyStyle Super Admin Panel — Complete Interactive State & UI
   Zero external dependencies. Persists locally via localStorage. */

(function () {
  'use strict';

  const STORAGE_KEY = 'findmystyle_super_admin_v2';
  const OPEN_MIN = 9 * 60;
  const CLOSE_MIN = 21 * 60;

  const DEFAULT_CATEGORIES = [
    'Hair',
    'Beard & Grooming',
    'Skin & Facial',
    'D-tan & Bleach',
    'Combos',
    'Nails & Spa',
    'Makeup',
    'Bridal',
    'Offers',
  ];

  const ROLE_PRESETS = [
    'Senior stylist',
    'Hair stylist',
    'Beautician',
    'Barber',
    'Hair & skin specialist',
    'Nail technician',
    'Makeup artist',
  ];

  const STAFF_COLORS = ['#3B1E4A', '#B76F60', '#2B9488', '#7D58A8', '#C98B7C', '#3F8FC4', '#9E4E45', '#5E8C3A'];

  const pad = (n) => String(n).padStart(2, '0');
  const todayKey = () => {
    const d = new Date();
    return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
  };
  const addDays = (dk, delta) => {
    const [y, m, d] = dk.split('-').map(Number);
    const dt = new Date(y, m - 1, d + delta);
    return `${dt.getFullYear()}-${pad(dt.getMonth() + 1)}-${pad(dt.getDate())}`;
  };
  const fmtMoney = (n) => `₹${Number(n || 0).toLocaleString('en-IN')}`;
  const fmtTime = (mins) => {
    const h24 = Math.floor(mins / 60) % 24;
    const m = mins % 60;
    const ap = h24 >= 12 ? 'PM' : 'AM';
    const h = h24 % 12 || 12;
    return `${h}:${pad(m)} ${ap}`;
  };
  const fmtDur = (min) => {
    if (min < 60) return `${min}m`;
    const h = Math.floor(min / 60);
    const m = min % 60;
    return m ? `${h}h ${m}m` : `${h}h`;
  };
  const initials = (name) =>
    String(name || '?')
      .trim()
      .split(/\s+/)
      .slice(0, 2)
      .map((w) => w[0]?.toUpperCase() || '')
      .join('');
  const uid = (p) => `${p}-${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 6)}`;
  const esc = (s) =>
    String(s ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');

  function createSeedState() {
    const t = todayKey();
    return {
      loggedIn: false,
      adminName: 'Super Admin',
      adminEmail: 'admin@findmystyle.app',
      settings: {
        platformName: 'FindMyStyle',
        hours: 'Mon – Sun · 9:00 AM – 9:00 PM',
        commissionPct: 8,
        gstEnabled: false,
        gstPct: 18,
      },
      salons: [
        { id: 'sal-1', name: "Vishnu's Unisex Beauty Salon", city: 'Attingal, Trivandrum', owner: 'Vishnu', phone: '+91 62387 70747', address: 'GHSS Junction, Nallumukku, Chirayinkeezhu Road, Attingal, Trivandrum', plan: 'Enterprise', status: 'active', rating: 4.9, chairs: 8 },
        { id: 'sal-2', name: 'Urban Scissors Studio', city: 'Kazhakootam, Trivandrum', owner: 'Karthik Raj', phone: '+91 94471 55331', plan: 'Pro', status: 'pending', rating: 0, chairs: 6 },
        { id: 'sal-3', name: 'Aura Beauty Lounge', city: 'Kowdiar, Trivandrum', owner: 'Neha Nair', phone: '+91 96339 77812', plan: 'Pro', status: 'pending', rating: 0, chairs: 5 },
      ],
      staff: [
        { id: 'st-1', salonId: 'sal-1', name: 'Sneha', role: 'Hair & skin specialist', phone: '90379 44556', color: '#7D58A8', onDuty: true },
        { id: 'st-2', salonId: 'sal-1', name: 'Rajesh', role: 'Senior stylist', phone: '98470 11221', color: '#3B1E4A', onDuty: true },
        { id: 'st-3', salonId: 'sal-1', name: 'Anjali', role: 'Beautician', phone: '94471 22334', color: '#B76F60', onDuty: true },
        { id: 'st-4', salonId: 'sal-1', name: 'Rahul', role: 'Hair stylist', phone: '96339 33445', color: '#2B9488', onDuty: true },
        { id: 'st-5', salonId: 'sal-1', name: 'Arun', role: 'Barber', phone: '94950 55667', color: '#C98B7C', onDuty: false },
        { id: 'st-6', salonId: 'sal-1', name: 'Maya', role: 'Makeup artist', phone: '81297 11902', color: '#3F8FC4', onDuty: true },
      ],
      clients: [
        { id: 'c-1', salonId: 'sal-1', name: 'Meera Nair', phone: '98470 21543', visits: 8, spend: 6450, lastVisit: t, note: 'Prefers Sneha · sensitive scalp' },
        { id: 'c-2', salonId: 'sal-1', name: 'Arjun Pillai', phone: '94471 30982', visits: 5, spend: 2150, lastVisit: t, note: 'Haircut + Beard regular' },
        { id: 'c-3', salonId: 'sal-1', name: 'Lakshmi Menon', phone: '90379 44120', visits: 11, spend: 12800, lastVisit: addDays(t, -2), note: 'Monthly facial at 10:30 AM' },
        { id: 'c-4', salonId: 'sal-1', name: 'Akhil Kumar', phone: '96339 18276', visits: 3, spend: 1397, lastVisit: t, note: 'Attingal walk-in' },
        { id: 'c-5', salonId: 'sal-1', name: 'Fathima S.', phone: '81297 65034', visits: 4, spend: 3980, lastVisit: addDays(t, -1), note: 'Booked via FindMyStyle Customer App' },
        { id: 'c-6', salonId: 'sal-1', name: 'Riya Thomas', phone: '99470 88761', visits: 6, spend: 5490, lastVisit: t, note: '' },
      ],
      services: [
        { id: 's-hcm', name: 'Haircut (Men)', category: 'Hair', durationMin: 30, price: 200, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-hcw', name: 'Haircut (Women)', category: 'Hair', durationMin: 45, price: 450, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-kid', name: 'Kids Haircut', category: 'Hair', durationMin: 20, price: 150, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-spa', name: 'Hair Spa', category: 'Hair', durationMin: 60, price: 900, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-hlt', name: 'Hair Highlighting (10 Strips) + Haircut', category: 'Hair', durationMin: 90, price: 1499, offerPercent: 0, note: 'Includes haircut (any style)', validUntil: '' },
        { id: 's-ker', name: 'Hair Treatment (Smoothening / Botox / Nanoplastia)', category: 'Offers', durationMin: 150, price: 0, offerPercent: 30, note: 'Permanent blow dry, Smoothening, Botox, Nanoplastia', validUntil: '10 Jan' },
        { id: 's-shv', name: 'Shaving / Clean Shave', category: 'Beard & Grooming', durationMin: 20, price: 100, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-brd', name: 'Beard Trim & Styling', category: 'Beard & Grooming', durationMin: 20, price: 120, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-dtn', name: 'D-tan / Bleach', category: 'D-tan & Bleach', durationMin: 30, price: 299, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-cdt', name: 'Cleanup + D-tan', category: 'D-tan & Bleach', durationMin: 45, price: 499, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-vpd', name: 'Veg Peel + D-tan', category: 'D-tan & Bleach', durationMin: 60, price: 649, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-ffa', name: 'Normal Facial + D-tan', category: 'Skin & Facial', durationMin: 60, price: 599, offerPercent: 0, note: 'Free eyebrow threading', validUntil: '' },
        { id: 's-hyd', name: 'Hydra Facial (Basic)', category: 'Skin & Facial', durationMin: 60, price: 899, offerPercent: 0, note: 'Eyebrow threading free', validUntil: '' },
        { id: 's-gal', name: 'Galvanic Facial', category: 'Skin & Facial', durationMin: 60, price: 599, offerPercent: 0, note: 'Eyebrow threading free', validUntil: '' },
        { id: 's-vit', name: 'Advance Premium (Vit C) Facial', category: 'Skin & Facial', durationMin: 75, price: 1800, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-prm', name: 'All Premium Facials', category: 'Offers', durationMin: 60, price: 0, offerPercent: 50, note: 'Festive special discount', validUntil: '10 Jan' },
        { id: 's-cb1', name: 'Haircut + Beard + D-tan', category: 'Combos', durationMin: 60, price: 399, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-cb2', name: 'Haircut + Beard + Hair Spa', category: 'Combos', durationMin: 75, price: 599, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-cb3', name: 'Haircut + Hair Highlight (Hot Stamps)', category: 'Combos', durationMin: 60, price: 599, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-cb4', name: 'Hair Spa + Basic Haircut', category: 'Combos', durationMin: 75, price: 699, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-ped', name: 'Pedicure', category: 'Nails & Spa', durationMin: 45, price: 799, offerPercent: 0, note: '', validUntil: '' },
        { id: 's-pmd', name: 'Pedicure + Manicure', category: 'Nails & Spa', durationMin: 75, price: 1299, offerPercent: 0, note: '', validUntil: '' },
      ],
      bookings: [
        { id: 'bk-1', salonId: 'sal-1', clientId: 'c-2', staffId: 'st-1', dateKey: t, startMin: 10 * 60, endMin: 10 * 60 + 30, serviceIds: ['s-hcm'], status: 'booked', kind: 'booking', note: '' },
        { id: 'bk-2', salonId: 'sal-1', clientId: 'c-1', staffId: 'st-1', dateKey: t, startMin: 10 * 60 + 30, endMin: 11 * 60 + 30, serviceIds: ['s-ffa'], status: 'booked', kind: 'booking', note: '' },
        { id: 'bk-3', salonId: 'sal-1', clientId: 'c-3', staffId: 'st-2', dateKey: t, startMin: 11 * 60, endMin: 12 * 60, serviceIds: ['s-hyd'], status: 'inService', kind: 'booking', note: '' },
        { id: 'bk-4', salonId: 'sal-1', clientId: 'c-4', staffId: 'st-4', dateKey: t, startMin: 12 * 60 + 30, endMin: 13 * 60 + 30, serviceIds: ['s-cb1'], status: 'waiting', kind: 'walkIn', note: 'Fade cut' },
        { id: 'bk-5', salonId: 'sal-1', clientId: 'c-6', staffId: 'st-6', dateKey: t, startMin: 16 * 60, endMin: 17 * 60 + 15, serviceIds: ['s-pmd'], status: 'completed', kind: 'booking', note: '' },
        { id: 'bk-6', salonId: 'sal-1', clientId: 'c-5', staffId: 'st-4', dateKey: t, startMin: 18 * 60, endMin: 19 * 60 + 30, serviceIds: ['s-hlt'], status: 'booked', kind: 'online', note: 'Booked via FindMyStyle Customer App' },
      ],
      invoices: [
        { id: 'inv-1', no: 1001, salonId: 'sal-1', clientId: 'c-1', staffId: 'st-1', items: [{ name: 'Hydra Facial (Basic)', price: 899 }], total: 899, isPaid: true, method: 'UPI', dateKey: t },
        { id: 'inv-2', no: 1002, salonId: 'sal-1', clientId: 'c-2', staffId: 'st-2', items: [{ name: 'Haircut + Beard + D-tan', price: 399 }], total: 399, isPaid: true, method: 'Cash', dateKey: t },
        { id: 'inv-3', no: 1003, salonId: 'sal-1', clientId: 'c-6', staffId: 'st-6', items: [{ name: 'Pedicure + Manicure', price: 1299 }], total: 1299, isPaid: true, method: 'Card', dateKey: t },
        { id: 'inv-4', no: 1004, salonId: 'sal-1', clientId: 'c-4', staffId: 'st-4', items: [{ name: 'Hair Spa + Basic Haircut', price: 699 }], total: 699, isPaid: false, method: '', dateKey: t },
        { id: 'inv-5', no: 1005, salonId: 'sal-1', clientId: 'c-3', staffId: 'st-3', items: [{ name: 'Advance Premium (Vit C) Facial', price: 1800 }], total: 1800, isPaid: false, method: '', dateKey: t },
      ],
      billSeq: 1006,
      revenueTrend: [
        { day: 'Mon', amt: 4200 },
        { day: 'Tue', amt: 5800 },
        { day: 'Wed', amt: 5100 },
        { day: 'Thu', amt: 6900 },
        { day: 'Fri', amt: 9200 },
        { day: 'Sat', amt: 12400 },
        { day: 'Sun', amt: 8650 },
      ],
    };
  }

  function loadState() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (raw) return JSON.parse(raw);
    } catch (_) {}
    return createSeedState();
  }

  let state = loadState();
  let ui = {
    page: 'dashboard',
    salonFilter: 'all',
    salonStatusFilter: 'all',
    salonQuery: '',
    bookingDate: todayKey(),
    bookingStatus: 'all',
    bookingQuery: '',
    clientQuery: '',
    staffFilter: 'all',
    staffQuery: '',
    serviceCategory: 'All',
    serviceQuery: '',
    billFilter: 'all',
  };

  function saveState() {
    try { localStorage.setItem(STORAGE_KEY, JSON.stringify(state)); } catch (_) {}
  }

  const byId = (arr, id) => arr.find((x) => x.id === id);
  const servicePrice = (s) => (s.offerPercent > 0 && s.price > 0 ? Math.round((s.price * (100 - s.offerPercent)) / 100) : s.price);
  const servicePriceLabel = (s) => (s.offerPercent > 0 && s.price <= 0 ? `${s.offerPercent}% OFF` : fmtMoney(s.price));
  const durationOf = (ids) => ids.reduce((sum, id) => sum + (byId(state.services, id)?.durationMin || 30), 0);
  const priceOf = (ids) => ids.reduce((sum, id) => sum + servicePrice(byId(state.services, id) || { price: 0, offerPercent: 0 }), 0);
  const servicesText = (ids) => (ids.length ? ids.map((id) => byId(state.services, id)?.name || 'Service').join(' + ') : 'Service');
  const allCategories = () => {
    const set = [...DEFAULT_CATEGORIES];
    state.services.forEach((s) => { if (s.category && !set.includes(s.category)) set.push(s.category); });
    return set;
  };
  const matchSalon = (item) => ui.salonFilter === 'all' || item.salonId === ui.salonFilter;
  const salonName = (id) => byId(state.salons, id)?.name || '—';
  const clientName = (id) => byId(state.clients, id)?.name || 'Walk-in Client';
  const staffName = (id) => byId(state.staff, id)?.name || 'Any stylist';
  const isActiveStatus = (st) => st === 'booked' || st === 'waiting' || st === 'inService';

  function findClash(staffId, dateKey, startMin, durMin, ignoreId) {
    const endMin = startMin + durMin;
    return state.bookings.find((b) => {
      if (b.id === ignoreId || b.staffId !== staffId || b.dateKey !== dateKey) return false;
      if (!isActiveStatus(b.status)) return false;
      return startMin < b.endMin && endMin > b.startMin;
    }) || null;
  }

  function bookingSlotsFor(staffId, dateKey, durMin) {
    const s = new Set();
    for (let m = OPEN_MIN; m <= CLOSE_MIN - Math.max(15, Math.min(30, durMin)); m += 30) {
      if (m + durMin <= CLOSE_MIN) s.add(m);
    }
    if (staffId) {
      state.bookings.forEach((b) => {
        if (b.staffId === staffId && b.dateKey === dateKey && isActiveStatus(b.status)) {
          if (b.endMin >= OPEN_MIN && b.endMin + durMin <= CLOSE_MIN) s.add(b.endMin);
        }
      });
    }
    return [...s].sort((a, b) => a - b);
  }

  function nextFreeSlot(staffId, dateKey, durMin) {
    const slots = bookingSlotsFor(staffId, dateKey, durMin);
    return slots.find((m) => !findClash(staffId, dateKey, m, durMin)) ?? null;
  }

  function freeStaffForWindow(salonId, dateKey, startMin, durMin, excludeStaffId) {
    return state.staff.filter((st) => {
      if (st.salonId !== salonId || !st.onDuty || st.id === excludeStaffId) return false;
      return !findClash(st.id, dateKey, startMin, durMin);
    });
  }

  function toast(msg) {
    const root = document.getElementById('toastRoot');
    const el = document.createElement('div');
    el.className = 'toast';
    el.textContent = msg;
    root.appendChild(el);
    setTimeout(() => { el.style.opacity = '0'; setTimeout(() => el.remove(), 220); }, 2800);
  }

  function openModal(html, onReady) {
    const overlay = document.getElementById('modalOverlay');
    const box = document.getElementById('modalBox');
    box.innerHTML = html;
    overlay.classList.remove('hidden');
    box.querySelectorAll('[data-close-modal]').forEach((b) => b.addEventListener('click', closeModal));
    if (onReady) onReady(box);
  }
  function closeModal() {
    document.getElementById('modalOverlay').classList.add('hidden');
  }
  document.getElementById('modalOverlay').addEventListener('click', (e) => {
    if (e.target.id === 'modalOverlay') closeModal();
  });

  function updateSidebarBadges() {
    const pendingSalons = state.salons.filter((s) => s.status === 'pending').length;
    const unpaidBills = state.invoices.filter((i) => !i.isPaid && matchSalon(i)).length;
    const pBadge = document.getElementById('navPendingBadge');
    const uBadge = document.getElementById('navUnpaidBadge');
    pBadge.textContent = pendingSalons;
    pBadge.style.display = pendingSalons ? 'inline-block' : 'none';
    uBadge.textContent = unpaidBills;
    uBadge.style.display = unpaidBills ? 'inline-block' : 'none';

    const sel = document.getElementById('globalSalonFilter');
    const prev = ui.salonFilter;
    sel.innerHTML = `<option value="all">All Salons (${state.salons.length})</option>` +
      state.salons.map((s) => `<option value="${s.id}">${esc(s.name)}</option>`).join('');
    sel.value = prev;
  }

  function renderAuthState() {
    document.getElementById('loginView').classList.toggle('hidden', state.loggedIn);
    document.getElementById('appShell').classList.toggle('hidden', !state.loggedIn);
    document.getElementById('sbUserName').textContent = state.adminName;
    document.getElementById('sbAvatar').textContent = initials(state.adminName);
    if (state.loggedIn) renderPage();
  }

  const PAGE_META = {
    dashboard: ['Dashboard', 'All onboarded salons · Live platform overview'],
    salons: ['Salons & Vendors', 'Approve, manage & monitor partner salons'],
    bookings: ['Bookings Calendar', 'Schedules, exact time ranges & extend slots'],
    clients: ['Clients Directory', 'Unified customer list across salons'],
    staff: ['Staff Management', 'Live duty status, availability & workload'],
    services: ['Services & Offers', 'Prices, durations, combos & % OFF offers'],
    billing: ['Billing & Invoices', 'Payments ledger & printable receipts'],
    settings: ['Platform Settings', 'FindMyStyle defaults, taxes & backup'],
  };

  function navigate(page) {
    ui.page = page;
    document.querySelectorAll('#sidebarNav .nav-item').forEach((btn) => {
      btn.classList.toggle('active', btn.dataset.page === page);
    });
    document.getElementById('sidebar').classList.remove('open');
    document.getElementById('sbBackdrop').classList.remove('open');
    renderPage();
  }

  function renderPage() {
    updateSidebarBadges();
    const [title, sub] = PAGE_META[ui.page] || ['Dashboard', ''];
    document.getElementById('topbarTitle').textContent = title;
    document.getElementById('topbarSubtitle').textContent =
      ui.salonFilter === 'all' ? sub : `${salonName(ui.salonFilter)} · Filtered view`;

    const root = document.getElementById('pageContent');
    if (ui.page === 'dashboard') renderDashboard(root);
    else if (ui.page === 'salons') renderSalons(root);
    else if (ui.page === 'bookings') renderBookings(root);
    else if (ui.page === 'clients') renderClients(root);
    else if (ui.page === 'staff') renderStaff(root);
    else if (ui.page === 'services') renderServices(root);
    else if (ui.page === 'billing') renderBilling(root);
    else if (ui.page === 'settings') renderSettings(root);
  }

  /* ===================== 1. DASHBOARD ===================== */
  function renderDashboard(root) {
    const salons = state.salons;
    const activeSalons = salons.filter((s) => s.status === 'active').length;
    const pendingSalons = salons.filter((s) => s.status === 'pending');
    const paid = state.invoices.filter((i) => i.isPaid && matchSalon(i));
    const unpaid = state.invoices.filter((i) => !i.isPaid && matchSalon(i));
    const totalRev = paid.reduce((a, b) => a + b.total, 0);
    const unpaidRev = unpaid.reduce((a, b) => a + b.total, 0);
    const cash = paid.filter((b) => b.method === 'Cash').reduce((a, b) => a + b.total, 0);
    const upi = paid.filter((b) => b.method === 'UPI').reduce((a, b) => a + b.total, 0);
    const card = paid.filter((b) => b.method === 'Card').reduce((a, b) => a + b.total, 0);
    const todayBookings = state.bookings.filter((b) => b.dateKey === todayKey() && matchSalon(b));
    const onlineBookings = state.bookings.filter((b) => b.kind === 'online' && b.status !== 'cancelled' && matchSalon(b));
    const activeOffers = state.services.filter((s) => s.offerPercent > 0 || s.category === 'Offers').length;

    const maxTrend = Math.max(...state.revenueTrend.map((d) => d.amt), 1);
    const barSvg = state.revenueTrend.map((d, i) => {
      const h = Math.round((d.amt / maxTrend) * 120);
      const x = 18 + i * 68;
      const y = 140 - h;
      const isLast = i === state.revenueTrend.length - 1;
      return `
        <rect x="${x}" y="${y}" width="42" height="${h}" rx="10" fill="${isLast ? '#B76F60' : '#3B1E4A'}" opacity="${isLast ? '1' : '0.86'}"/>
        <text x="${x + 21}" y="${y - 6}" text-anchor="middle" font-size="10" font-weight="700" fill="#6E5E76">₹${(d.amt / 1000).toFixed(1)}k</text>
        <text x="${x + 21}" y="160" text-anchor="middle" font-size="11" font-weight="600" fill="#6E5E76">${d.day}</text>
      `;
    }).join('');

    const salonStats = salons.map((s) => {
      const rev = state.invoices.filter((i) => i.isPaid && i.salonId === s.id).reduce((a, b) => a + b.total, 0);
      const bk = state.bookings.filter((b) => b.salonId === s.id).length;
      return { ...s, rev, bk };
    }).sort((a, b) => b.rev - a.rev);

    root.innerHTML = `
      ${pendingSalons.length ? `
        <div class="alert-bar">
          <div class="alert-ico">⏳</div>
          <div class="alert-text">
            <strong>${pendingSalons.length} salon vendor${pendingSalons.length > 1 ? 's' : ''} awaiting approval</strong>
            <small>${esc(pendingSalons.map((p) => p.name).join(', '))}</small>
          </div>
          <button class="btn btn-gold btn-sm" id="dashReviewBtn">Review & Approve</button>
        </div>` : ''}

      ${onlineBookings.length ? `
        <div class="alert-bar" style="background:var(--plum-soft);border-color:rgba(59,30,74,0.22);">
          <div class="alert-ico">📱</div>
          <div class="alert-text">
            <strong>${onlineBookings.length} live online booking${onlineBookings.length > 1 ? 's' : ''} from Customer App</strong>
            <small>${esc(onlineBookings.slice(0, 3).map((o) => `${clientName(o.clientId)} @ ${salonName(o.salonId)} (${fmtTime(o.startMin)})`).join(' · '))}</small>
          </div>
          <button class="btn btn-primary btn-sm" id="dashOnlineBtn">View Online</button>
        </div>` : ''}

      <div class="hero-banner">
        <div>
          <div class="hero-kicker">Platform Revenue Collected</div>
          <div class="hero-value">${fmtMoney(totalRev)}</div>
          <div class="hero-sub">${paid.length} paid invoices · ${unpaid.length} pending (${fmtMoney(unpaidRev)}) · ${state.settings.commissionPct}% platform commission (${fmtMoney(Math.round(totalRev * state.settings.commissionPct / 100))})</div>
        </div>
        <div class="pay-splits">
          <div class="pay-split"><span>Cash</span><strong>${fmtMoney(cash)}</strong></div>
          <div class="pay-split"><span>UPI</span><strong>${fmtMoney(upi)}</strong></div>
          <div class="pay-split"><span>Card</span><strong>${fmtMoney(card)}</strong></div>
        </div>
      </div>

      <div class="kpi-grid">
        <div class="kpi-card">
          <div class="kpi-top">
            <div class="kpi-icon" style="background:var(--plum-soft);color:var(--plum)">🏬</div>
            <span class="kpi-trend b-ok">${activeSalons} active</span>
          </div>
          <div class="kpi-val">${salons.length}</div>
          <div class="kpi-label">Registered Salons</div>
        </div>
        <div class="kpi-card">
          <div class="kpi-top">
            <div class="kpi-icon" style="background:var(--gold-soft);color:var(--gold)">📅</div>
            <span class="kpi-trend b-gold">${todayBookings.filter((b) => isActiveStatus(b.status)).length} active</span>
          </div>
          <div class="kpi-val">${todayBookings.length}</div>
          <div class="kpi-label">Today's Bookings</div>
        </div>
        <div class="kpi-card">
          <div class="kpi-top">
            <div class="kpi-icon" style="background:var(--teal-soft);color:var(--teal)">📱</div>
            <span class="kpi-trend b-plum">Customer App</span>
          </div>
          <div class="kpi-val">${onlineBookings.length}</div>
          <div class="kpi-label">Online Bookings</div>
        </div>
        <div class="kpi-card">
          <div class="kpi-top">
            <div class="kpi-icon" style="background:var(--danger-soft);color:var(--danger)">🏷️</div>
            <span class="kpi-trend b-plum">${state.services.length} total</span>
          </div>
          <div class="kpi-val">${activeOffers}</div>
          <div class="kpi-label">Active % Offers</div>
        </div>
      </div>

      <div class="grid-2">
        <div class="card">
          <div class="card-head">
            <div><h4>Weekly Revenue Trend</h4><span>Across all partner salons</span></div>
            <span class="badge b-ok">+18% vs last week</span>
          </div>
          <svg viewBox="0 0 500 175" width="100%" style="display:block;max-height:220px;">
            <line x1="10" y1="140" x2="490" y2="140" stroke="#F1E9DF" stroke-width="1.5"/>
            ${barSvg}
          </svg>
        </div>

        <div class="card">
          <div class="card-head">
            <div><h4>Top Performing Salons</h4><span>By collected revenue</span></div>
            <button class="btn btn-outline btn-sm" id="dashSalonsBtn">Manage</button>
          </div>
          ${salonStats.slice(0, 5).map((s, idx) => `
            <div class="leader-item">
              <div class="leader-rank">${idx + 1}</div>
              <div class="leader-info">
                <strong>${esc(s.name)}</strong>
                <small>${esc(s.city)} · ${s.bk} bookings · <span class="badge ${s.status === 'active' ? 'b-ok' : s.status === 'pending' ? 'b-gold' : 'b-danger'}" style="padding:1px 6px;font-size:9.5px">${s.status}</span></small>
              </div>
              <div class="leader-amt">${fmtMoney(s.rev)}</div>
            </div>
          `).join('')}
        </div>
      </div>

      <div class="card">
        <div class="card-head">
          <div><h4>Today's Live Bookings</h4><span>Quick snapshot across salons</span></div>
          <button class="btn btn-soft btn-sm" id="dashBookingsBtn">Open Calendar →</button>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Time</th><th>Client</th><th>Salon</th><th>Services</th><th>Stylist</th><th>Status</th></tr></thead>
            <tbody>
              ${todayBookings.slice(0, 6).map((b) => `
                <tr>
                  <td><strong>${fmtTime(b.startMin)}</strong><div class="cell-sub">to ${fmtTime(b.endMin)}</div></td>
                  <td><div class="cell-title">${esc(clientName(b.clientId))} ${b.kind === 'online' ? '<span class="badge b-plum" style="font-size:9px;padding:1px 6px;margin-left:4px;">ONLINE</span>' : b.kind === 'walkIn' ? '<span class="badge b-teal" style="font-size:9px;padding:1px 6px;margin-left:4px;">WALK-IN</span>' : ''}</div></td>
                  <td>${esc(salonName(b.salonId))}</td>
                  <td>${esc(servicesText(b.serviceIds))}</td>
                  <td>${esc(staffName(b.staffId))}</td>
                  <td>${statusBadge(b.status)}</td>
                </tr>
              `).join('') || '<tr><td colspan="6" style="text-align:center;color:var(--muted);padding:24px;">No bookings today.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>
    `;

    root.querySelector('#dashReviewBtn')?.addEventListener('click', () => { ui.salonStatusFilter = 'pending'; navigate('salons'); });
    root.querySelector('#dashOnlineBtn')?.addEventListener('click', () => { ui.bookingStatus = 'online'; navigate('bookings'); });
    root.querySelector('#dashSalonsBtn')?.addEventListener('click', () => navigate('salons'));
    root.querySelector('#dashBookingsBtn')?.addEventListener('click', () => navigate('bookings'));
  }

  function statusBadge(st) {
    const map = {
      booked: ['b-plum', 'Booked'],
      waiting: ['b-gold', 'Waiting'],
      inService: ['b-teal', 'In chair'],
      completed: ['b-ok', 'Completed'],
      cancelled: ['b-muted', 'Cancelled'],
    };
    const [cls, label] = map[st] || ['b-muted', st];
    return `<span class="badge ${cls}">${label}</span>`;
  }

  /* ===================== 2. SALONS / VENDORS ===================== */
  function renderSalons(root) {
    const q = ui.salonQuery.toLowerCase();
    const list = state.salons.filter((s) => {
      if (ui.salonStatusFilter !== 'all' && s.status !== ui.salonStatusFilter) return false;
      if (q && !`${s.name} ${s.city} ${s.owner}`.toLowerCase().includes(q)) return false;
      return true;
    });

    root.innerHTML = `
      <div class="page-head">
        <div><h3>Salons & Vendors</h3><p>${state.salons.length} partner salons registered on FindMyStyle</p></div>
        <div class="page-actions"><button class="btn btn-primary" id="addSalonBtn">+ Add Salon</button></div>
      </div>

      <div class="toolbar">
        <div class="search-box">
          <span class="s-ico">🔍</span>
          <input id="salonSearchInput" placeholder="Search salon, city or owner..." value="${esc(ui.salonQuery)}" />
        </div>
        <div class="pill-bar">
          ${['all', 'active', 'pending', 'suspended'].map((f) =>
            `<button class="pill ${ui.salonStatusFilter === f ? 'active' : ''}" data-sfilt="${f}">${f[0].toUpperCase() + f.slice(1)}</button>`
          ).join('')}
        </div>
      </div>

      <div class="staff-grid">
        ${list.map((s) => {
          const sBadge = s.status === 'active' ? 'b-ok' : s.status === 'pending' ? 'b-gold' : 'b-danger';
          const bkCount = state.bookings.filter((b) => b.salonId === s.id).length;
          const stCount = state.staff.filter((st) => st.salonId === s.id).length;
          const rev = state.invoices.filter((i) => i.isPaid && i.salonId === s.id).reduce((a, b) => a + b.total, 0);
          return `
            <div class="salon-card">
              <div class="staff-top">
                <div class="avatar" style="background:var(--plum);width:44px;height:44px;">${initials(s.name)}</div>
                <div style="flex:1;min-width:0;">
                  <div class="cell-title">${esc(s.name)}</div>
                  <div class="cell-sub">${esc(s.city)} · ${esc(s.owner)}</div>
                  <div class="cell-sub">${esc(s.phone)}</div>
                </div>
                <span class="badge ${sBadge}">${s.status}</span>
              </div>
              <div class="staff-metrics">
                <div><strong>${stCount}</strong><span>Staff</span></div>
                <div><strong>${bkCount}</strong><span>Bookings</span></div>
                <div><strong style="color:var(--plum)">${fmtMoney(rev)}</strong><span>Revenue</span></div>
              </div>
              <div class="card-foot">
                <span class="badge b-plum">${esc(s.plan)} · ${s.chairs} chairs</span>
                <div style="display:flex;gap:6px;">
                  ${s.status === 'pending' ? `<button class="btn btn-ok btn-sm" data-approve="${s.id}">Approve</button>` : ''}
                  ${s.status === 'active' ? `<button class="btn btn-danger btn-sm" data-suspend="${s.id}">Suspend</button>` : ''}
                  ${s.status === 'suspended' ? `<button class="btn btn-ok btn-sm" data-activate="${s.id}">Activate</button>` : ''}
                  <button class="btn btn-outline btn-sm" data-edit-salon="${s.id}">Edit</button>
                </div>
              </div>
            </div>
          `;
        }).join('') || '<div class="card" style="grid-column:1/-1;text-align:center;color:var(--muted);">No salons match this filter.</div>'}
      </div>
    `;

    root.querySelector('#addSalonBtn').addEventListener('click', () => openSalonModal(null));
    root.querySelector('#salonSearchInput').addEventListener('input', (e) => { ui.salonQuery = e.target.value; renderSalons(root); });
    root.querySelectorAll('[data-sfilt]').forEach((b) => b.addEventListener('click', () => { ui.salonStatusFilter = b.dataset.sfilt; renderSalons(root); }));
    root.querySelectorAll('[data-approve]').forEach((b) => b.addEventListener('click', () => { byId(state.salons, b.dataset.approve).status = 'active'; saveState(); toast('Salon approved & activated!'); renderPage(); }));
    root.querySelectorAll('[data-suspend]').forEach((b) => b.addEventListener('click', () => { byId(state.salons, b.dataset.suspend).status = 'suspended'; saveState(); toast('Salon suspended.'); renderPage(); }));
    root.querySelectorAll('[data-activate]').forEach((b) => b.addEventListener('click', () => { byId(state.salons, b.dataset.activate).status = 'active'; saveState(); toast('Salon re-activated!'); renderPage(); }));
    root.querySelectorAll('[data-edit-salon]').forEach((b) => b.addEventListener('click', () => openSalonModal(byId(state.salons, b.dataset.editSalon))));
  }

  function openSalonModal(existing) {
    openModal(`
      <div class="modal-head"><div><h4>${existing ? 'Edit salon' : 'Add new salon'}</h4><p>Vendor profile & subscription plan</p></div><button class="icon-btn" data-close-modal>✕</button></div>
      <div class="modal-body">
        <div class="field"><label>Salon name</label><input id="mSalName" value="${esc(existing?.name || '')}" placeholder="e.g. Studio Bloom Unisex Salon" /></div>
        <div class="form-row">
          <div class="field"><label>Owner name</label><input id="mSalOwner" value="${esc(existing?.owner || '')}" placeholder="Owner full name" /></div>
          <div class="field"><label>City</label><input id="mSalCity" value="${esc(existing?.city || '')}" placeholder="e.g. Kochi" /></div>
        </div>
        <div class="form-row">
          <div class="field"><label>Phone</label><input id="mSalPhone" value="${esc(existing?.phone || '')}" placeholder="+91 ..." /></div>
          <div class="field"><label>Chairs</label><input id="mSalChairs" type="number" value="${existing?.chairs || 4}" /></div>
        </div>
        <div class="form-row">
          <div class="field"><label>Plan</label><select id="mSalPlan">${['Starter', 'Pro', 'Enterprise'].map((p) => `<option ${existing?.plan === p ? 'selected' : ''}>${p}</option>`).join('')}</select></div>
          <div class="field"><label>Status</label><select id="mSalStatus">${['active', 'pending', 'suspended'].map((p) => `<option ${existing?.status === p ? 'selected' : ''}>${p}</option>`).join('')}</select></div>
        </div>
      </div>
      <div class="modal-foot">
        ${existing ? `<button class="btn btn-danger" id="mDelSal" style="margin-right:auto">Delete</button>` : ''}
        <button class="btn btn-outline" data-close-modal>Cancel</button>
        <button class="btn btn-primary" id="mSaveSal">${existing ? 'Save changes' : 'Add salon'}</button>
      </div>
    `, (box) => {
      box.querySelector('#mDelSal')?.addEventListener('click', () => {
        state.salons = state.salons.filter((x) => x.id !== existing.id);
        saveState(); closeModal(); toast('Salon deleted.'); renderPage();
      });
      box.querySelector('#mSaveSal').addEventListener('click', () => {
        const name = box.querySelector('#mSalName').value.trim();
        if (!name) return toast('Enter salon name.');
        const data = {
          name,
          owner: box.querySelector('#mSalOwner').value.trim() || 'Partner',
          city: box.querySelector('#mSalCity').value.trim() || '—',
          phone: box.querySelector('#mSalPhone').value.trim(),
          chairs: Number(box.querySelector('#mSalChairs').value) || 4,
          plan: box.querySelector('#mSalPlan').value,
          status: box.querySelector('#mSalStatus').value,
        };
        if (existing) Object.assign(existing, data);
        else state.salons.push({ id: uid('sal'), rating: 5.0, ...data });
        saveState(); closeModal(); toast(existing ? 'Salon updated.' : 'Salon added!'); renderPage();
      });
    });
  }

  /* ===================== 3. BOOKINGS CALENDAR ===================== */
  function renderBookings(root) {
    const q = ui.bookingQuery.toLowerCase();
    const list = state.bookings
      .filter((b) => matchSalon(b) && b.dateKey === ui.bookingDate)
      .filter((b) => {
        if (ui.bookingStatus === 'online') {
          if (b.kind !== 'online') return false;
        } else if (ui.bookingStatus !== 'all' && b.status !== ui.bookingStatus) {
          return false;
        }
        if (q && !`${clientName(b.clientId)} ${staffName(b.staffId)} ${servicesText(b.serviceIds)}`.toLowerCase().includes(q)) return false;
        return true;
      })
      .sort((a, b) => a.startMin - b.startMin);

    const groups = { Morning: [], Afternoon: [], Evening: [] };
    list.forEach((b) => {
      const p = b.startMin < 12 * 60 ? 'Morning' : b.startMin < 17 * 60 ? 'Afternoon' : 'Evening';
      groups[p].push(b);
    });

    root.innerHTML = `
      <div class="page-head">
        <div><h3>Bookings Calendar</h3><p>${list.length} booking${list.length === 1 ? '' : 's'} on ${ui.bookingDate === todayKey() ? 'Today' : ui.bookingDate} · Exact start → end slots</p></div>
        <div class="page-actions">
          <input type="date" id="bkDateInput" class="salon-filter-select" value="${ui.bookingDate}" />
          <button class="btn btn-outline btn-sm" id="bkTodayBtn">Today</button>
          <button class="btn btn-primary btn-sm" id="bkNewBtn">+ Book Slot</button>
        </div>
      </div>

      <div class="toolbar">
        <div class="search-box">
          <span class="s-ico">🔍</span>
          <input id="bkSearchInput" placeholder="Search client, stylist or service..." value="${esc(ui.bookingQuery)}" />
        </div>
        <div class="pill-bar">
          ${['all', 'online', 'booked', 'waiting', 'inService', 'completed'].map((st) =>
            `<button class="pill ${ui.bookingStatus === st ? 'active' : ''}" data-bstat="${st}">${st === 'inService' ? 'In chair' : st === 'online' ? 'Online App' : st[0].toUpperCase() + st.slice(1)}</button>`
          ).join('')}
        </div>
      </div>

      ${!list.length ? `<div class="card" style="text-align:center;padding:40px;color:var(--muted);">No bookings on this date. Click <strong>+ Book Slot</strong> to schedule one.</div>` : ''}

      ${Object.entries(groups).filter(([, arr]) => arr.length).map(([period, arr]) => `
        <div class="period-head">${period} <span>${period === 'Morning' ? '9 AM – 12 PM' : period === 'Afternoon' ? '12 PM – 5 PM' : '5 PM – 9 PM'} · ${arr.length}</span></div>
        ${arr.map((b) => `
          <div class="booking-row ${b.status}">
            <div class="time-col">
              <strong>${fmtTime(b.startMin)}</strong>
              <small>to ${fmtTime(b.endMin)}</small>
            </div>
            <div>
              <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;">
                <span class="cell-title">${esc(clientName(b.clientId))}</span>
                ${b.kind === 'online' ? '<span class="badge b-plum" style="font-size:9.5px;padding:1px 6px;">ONLINE</span>' : b.kind === 'walkIn' ? '<span class="badge b-teal" style="font-size:9.5px;padding:1px 6px;">WALK-IN</span>' : ''}
                ${statusBadge(b.status)}
              </div>
              <div class="cell-sub" style="margin-top:2px;">${esc(servicesText(b.serviceIds))} · <strong>${fmtDur(b.endMin - b.startMin)}</strong> · <strong>${fmtMoney(priceOf(b.serviceIds))}</strong></div>
              <div class="cell-sub">${esc(salonName(b.salonId))} · Stylist: <strong>${esc(staffName(b.staffId))}</strong></div>
            </div>
            <div class="booking-actions">
              ${isActiveStatus(b.status) ? `<button class="btn btn-gold btn-sm" data-extend="${b.id}">+ Extend</button>` : ''}
              ${b.status === 'booked' ? `<button class="btn btn-soft btn-sm" data-act="checkin" data-id="${b.id}">Check in</button>` : ''}
              ${b.status === 'waiting' ? `<button class="btn btn-soft btn-sm" data-act="start" data-id="${b.id}">Start</button>` : ''}
              ${b.status === 'inService' ? `<button class="btn btn-primary btn-sm" data-act="finish" data-id="${b.id}">Finish & Bill</button>` : ''}
              ${isActiveStatus(b.status) ? `<button class="btn btn-outline btn-sm" data-act="cancel" data-id="${b.id}">Cancel</button>` : ''}
            </div>
          </div>
        `).join('')}
      `).join('')}
    `;

    root.querySelector('#bkDateInput').addEventListener('change', (e) => { ui.bookingDate = e.target.value || todayKey(); renderBookings(root); });
    root.querySelector('#bkTodayBtn').addEventListener('click', () => { ui.bookingDate = todayKey(); renderBookings(root); });
    root.querySelector('#bkNewBtn').addEventListener('click', () => openBookingModal());
    root.querySelector('#bkSearchInput').addEventListener('input', (e) => { ui.bookingQuery = e.target.value; renderBookings(root); });
    root.querySelectorAll('[data-bstat]').forEach((b) => b.addEventListener('click', () => { ui.bookingStatus = b.dataset.bstat; renderBookings(root); }));
    root.querySelectorAll('[data-extend]').forEach((b) => b.addEventListener('click', () => openExtendModal(b.dataset.extend)));
    root.querySelectorAll('[data-act]').forEach((b) => b.addEventListener('click', () => {
      const bk = byId(state.bookings, b.dataset.id);
      if (!bk) return;
      if (b.dataset.act === 'checkin') { bk.status = 'waiting'; toast('Client checked in to queue.'); }
      else if (b.dataset.act === 'start') { bk.status = 'inService'; toast('Service started.'); }
      else if (b.dataset.act === 'cancel') { bk.status = 'cancelled'; toast('Booking cancelled.'); }
      else if (b.dataset.act === 'finish') {
        bk.status = 'completed';
        const items = bk.serviceIds.map((id) => { const s = byId(state.services, id); return { name: s?.name || 'Service', price: servicePrice(s || {}) }; });
        const total = items.reduce((a, x) => a + x.price, 0);
        state.invoices.unshift({ id: uid('inv'), no: state.billSeq++, salonId: bk.salonId, clientId: bk.clientId, staffId: bk.staffId, items, total, isPaid: false, method: '', dateKey: todayKey() });
        toast(`Completed! Invoice #${state.billSeq - 1} created (${fmtMoney(total)}).`);
      }
      saveState(); renderPage();
    }));
  }

  function openBookingModal(preStaffId = '', preDate = '') {
    let selectedServices = ['s-hcm'];
    const salonDefault = ui.salonFilter === 'all' ? state.salons[0]?.id : ui.salonFilter;
    let chosenDate = preDate || ui.bookingDate;
    let chosenStart = 10 * 60;

    function renderInner(box) {
      const salonId = box.querySelector('#bkSalon')?.value || salonDefault;
      const staffId = box.querySelector('#bkStaff')?.value ?? preStaffId;
      const dur = durationOf(selectedServices);
      const price = priceOf(selectedServices);
      const slots = bookingSlotsFor(staffId || null, chosenDate, dur);
      const clash = staffId ? findClash(staffId, chosenDate, chosenStart, dur) : null;

      box.querySelector('#bkSvcSummary').textContent = `${fmtDur(dur)} · ${fmtMoney(price)}`;
      box.querySelector('#bkSlotBanner').className = `slot-banner ${clash ? 'clash' : 'ok'}`;
      box.querySelector('#bkSlotBanner').innerHTML = clash
        ? `⚠️ <strong>${fmtTime(chosenStart)} → ${fmtTime(chosenStart + dur)}</strong> clashes with <strong>${esc(clientName(clash.clientId))}</strong> (free at ${fmtTime(clash.endMin)}).`
        : `✅ <strong>${fmtTime(chosenStart)} → ${fmtTime(chosenStart + dur)}</strong> (${fmtDur(dur)}) · Staff automatically frees up at <strong>${fmtTime(chosenStart + dur)}</strong>.`;

      box.querySelector('#bkSlotGrid').innerHTML = slots.map((m) => {
        const busy = staffId && findClash(staffId, chosenDate, m, dur);
        return `<button type="button" class="chip-pick ${chosenStart === m ? 'active' : ''}" data-slot="${m}" style="${busy && chosenStart !== m ? 'background:var(--danger-soft);color:var(--danger);border-color:var(--danger-border);' : ''}">${fmtTime(m)}${busy ? ' · Busy' : ''}</button>`;
      }).join('');
      box.querySelectorAll('[data-slot]').forEach((btn) => btn.addEventListener('click', () => { chosenStart = Number(btn.dataset.slot); renderInner(box); }));
    }

    openModal(`
      <div class="modal-head"><div><h4>Book new appointment</h4><p>Duration locks slot automatically & opens right after</p></div><button class="icon-btn" data-close-modal>✕</button></div>
      <div class="modal-body">
        <div class="form-row">
          <div class="field"><label>Salon</label><select id="bkSalon">${state.salons.map((s) => `<option value="${s.id}" ${s.id === salonDefault ? 'selected' : ''}>${esc(s.name)}</option>`).join('')}</select></div>
          <div class="field"><label>Client</label><select id="bkClient">${state.clients.map((c) => `<option value="${c.id}">${esc(c.name)} (${esc(c.phone)})</option>`).join('')}</select></div>
        </div>
        <div class="form-row">
          <div class="field"><label>Date</label><input type="date" id="bkDate" value="${chosenDate}" /></div>
          <div class="field"><label>Stylist</label><select id="bkStaff"><option value="">Any available stylist</option>${state.staff.map((st) => `<option value="${st.id}" ${st.id === preStaffId ? 'selected' : ''}>${esc(st.name)} · ${esc(st.role)}</option>`).join('')}</select></div>
        </div>
        <div class="field">
          <label>Booking source</label>
          <select id="bkKind">
            <option value="online">Online App (FindMyStyle Customer)</option>
            <option value="booking" selected>Phone / Desk Booking</option>
            <option value="walkIn">Walk-in</option>
          </select>
        </div>
        <div class="field">
          <label>Services <span id="bkSvcSummary" style="float:right;color:var(--plum)"></span></label>
          <div class="chip-picker" id="bkSvcChips" style="max-height:130px;overflow-y:auto;">
            ${state.services.map((s) => `<button type="button" class="chip-pick ${selectedServices.includes(s.id) ? 'active' : ''}" data-svc="${s.id}">${esc(s.name)} · ${s.durationMin}m · ${servicePriceLabel(s)}</button>`).join('')}
          </div>
        </div>
        <div class="field">
          <label>Time slot</label>
          <div id="bkSlotBanner" class="slot-banner"></div>
          <div class="chip-picker" id="bkSlotGrid" style="max-height:120px;overflow-y:auto;"></div>
        </div>
      </div>
      <div class="modal-foot">
        <button class="btn btn-outline" data-close-modal>Cancel</button>
        <button class="btn btn-primary" id="bkSaveBtn">Confirm Booking</button>
      </div>
    `, (box) => {
      box.querySelectorAll('[data-svc]').forEach((btn) => btn.addEventListener('click', () => {
        const id = btn.dataset.svc;
        if (selectedServices.includes(id)) selectedServices = selectedServices.filter((x) => x !== id);
        else selectedServices.push(id);
        btn.classList.toggle('active');
        renderInner(box);
      }));
      box.querySelector('#bkDate').addEventListener('change', (e) => { chosenDate = e.target.value; renderInner(box); });
      box.querySelector('#bkStaff').addEventListener('change', () => renderInner(box));
      box.querySelector('#bkSalon').addEventListener('change', () => renderInner(box));
      renderInner(box);

      box.querySelector('#bkSaveBtn').addEventListener('click', () => {
        if (!selectedServices.length) return toast('Pick at least one service.');
        const dur = durationOf(selectedServices);
        state.bookings.push({
          id: uid('bk'),
          salonId: box.querySelector('#bkSalon').value,
          clientId: box.querySelector('#bkClient').value,
          staffId: box.querySelector('#bkStaff').value || null,
          dateKey: chosenDate,
          startMin: chosenStart,
          endMin: chosenStart + dur,
          serviceIds: [...selectedServices],
          status: 'booked',
          kind: box.querySelector('#bkKind')?.value || 'booking',
          note: box.querySelector('#bkKind')?.value === 'online' ? 'Booked via FindMyStyle Customer App' : '',
        });
        ui.bookingDate = chosenDate;
        saveState(); closeModal(); toast(`Booked for ${chosenDate} at ${fmtTime(chosenStart)}!`); navigate('bookings');
      });
    });
  }

  function openExtendModal(bookingId) {
    const bk = byId(state.bookings, bookingId);
    if (!bk) return;
    let extras = [];

    function renderExtend(box) {
      const extraDur = durationOf(extras);
      const extraPrice = priceOf(extras);
      const newEnd = bk.endMin + extraDur;
      const clash = bk.staffId && extras.length ? findClash(bk.staffId, bk.dateKey, bk.endMin, extraDur, bk.id) : null;
      const freeAlts = clash ? freeStaffForWindow(bk.salonId, bk.dateKey, bk.endMin, extraDur, bk.staffId) : [];

      const preview = box.querySelector('#extPreview');
      if (!extras.length) {
        preview.className = 'slot-banner';
        preview.innerHTML = `Pick one or more extra services below to extend <strong>${fmtTime(bk.startMin)} → ${fmtTime(bk.endMin)}</strong>.`;
        box.querySelector('#extActions').innerHTML = '';
        box.querySelector('#extConfirmBtn').disabled = true;
      } else if (!clash) {
        preview.className = 'slot-banner ok';
        preview.innerHTML = `✅ <strong>Extended: ${fmtTime(bk.startMin)} → ${fmtTime(newEnd)} (+${extraDur}m · +${fmtMoney(extraPrice)})</strong> — ${esc(staffName(bk.staffId))} is free!`;
        box.querySelector('#extActions').innerHTML = '';
        box.querySelector('#extConfirmBtn').disabled = false;
        box.querySelector('#extConfirmBtn').textContent = `Extend to ${fmtTime(newEnd)}`;
      } else {
        preview.className = 'slot-banner clash';
        preview.innerHTML = `⚠️ Clash! <strong>${esc(staffName(bk.staffId))}</strong> already has <strong>${esc(clientName(clash.clientId))}</strong> (${fmtTime(clash.startMin)} → ${fmtTime(clash.endMin)}).`;
        box.querySelector('#extConfirmBtn').disabled = true;
        box.querySelector('#extActions').innerHTML = `
          <div style="display:flex;flex-wrap:wrap;gap:8px;margin-top:8px;">
            ${freeAlts.map((alt) => `<button type="button" class="btn btn-ok btn-sm" data-split="${alt.id}">Assign ${esc(alt.name)} (${fmtTime(bk.endMin)})</button>`).join('')}
            <button type="button" class="btn btn-primary btn-sm" id="extShiftBtn">Shift ${esc(clientName(clash.clientId).split(' ')[0])} to ${fmtTime(newEnd)}</button>
            <button type="button" class="btn btn-danger btn-sm" id="extForceBtn">Extend anyway</button>
          </div>
        `;
        box.querySelectorAll('[data-split]').forEach((btn) => btn.addEventListener('click', () => {
          state.bookings.push({ id: uid('bk'), salonId: bk.salonId, clientId: bk.clientId, staffId: btn.dataset.split, dateKey: bk.dateKey, startMin: bk.endMin, endMin: newEnd, serviceIds: [...extras], status: 'booked', kind: bk.kind, note: 'Extended service split' });
          saveState(); closeModal(); toast(`Extra service assigned to ${staffName(btn.dataset.split)} at ${fmtTime(bk.endMin)}.`); renderPage();
        }));
        box.querySelector('#extShiftBtn').addEventListener('click', () => {
          bk.serviceIds.push(...extras);
          bk.endMin = newEnd;
          let minStart = newEnd;
          state.bookings.filter((o) => o.id !== bk.id && o.staffId === bk.staffId && o.dateKey === bk.dateKey && isActiveStatus(o.status)).sort((a, b) => a.startMin - b.startMin).forEach((o) => {
            if (o.startMin >= bk.startMin && o.startMin < minStart) { const d = o.endMin - o.startMin; o.startMin = minStart; o.endMin = minStart + d; minStart = o.endMin; }
          });
          saveState(); closeModal(); toast(`Extended to ${fmtTime(newEnd)} & shifted overlapping bookings.`); renderPage();
        });
        box.querySelector('#extForceBtn').addEventListener('click', () => {
          bk.serviceIds.push(...extras); bk.endMin = newEnd;
          saveState(); closeModal(); toast(`Extended to ${fmtTime(newEnd)} (overlap).`); renderPage();
        });
      }
    }

    openModal(`
      <div class="modal-head"><div><h4>Extend Visit & Add Service</h4><p>${esc(clientName(bk.clientId))} · Currently ${fmtTime(bk.startMin)} → ${fmtTime(bk.endMin)}</p></div><button class="icon-btn" data-close-modal>✕</button></div>
      <div class="modal-body">
        <div class="slot-banner"><span>Current: <strong>${esc(servicesText(bk.serviceIds))}</strong> (${fmtMoney(priceOf(bk.serviceIds))})</span></div>
        <div id="extPreview" class="slot-banner"></div>
        <div id="extActions"></div>
        <div class="field" style="margin-top:12px;">
          <label>Select extra services to add</label>
          <div class="chip-picker" style="max-height:190px;overflow-y:auto;">
            ${state.services.map((s) => `<button type="button" class="chip-pick" data-extsvc="${s.id}">${esc(s.name)} · +${s.durationMin}m · ${servicePriceLabel(s)}</button>`).join('')}
          </div>
        </div>
      </div>
      <div class="modal-foot">
        <button class="btn btn-outline" data-close-modal>Close</button>
        <button class="btn btn-primary" id="extConfirmBtn" disabled>Extend Slot</button>
      </div>
    `, (box) => {
      box.querySelectorAll('[data-extsvc]').forEach((btn) => btn.addEventListener('click', () => {
        const id = btn.dataset.extsvc;
        if (extras.includes(id)) extras = extras.filter((x) => x !== id);
        else extras.push(id);
        btn.classList.toggle('active');
        renderExtend(box);
      }));
      box.querySelector('#extConfirmBtn').addEventListener('click', () => {
        bk.serviceIds.push(...extras);
        bk.endMin = bk.startMin + durationOf(bk.serviceIds);
        saveState(); closeModal(); toast(`Visit extended to ${fmtTime(bk.endMin)}!`); renderPage();
      });
      renderExtend(box);
    });
  }

  /* ===================== 4. CLIENTS ===================== */
  function renderClients(root) {
    const q = ui.clientQuery.toLowerCase();
    const list = state.clients.filter((c) => matchSalon(c) && (!q || `${c.name} ${c.phone} ${salonName(c.salonId)}`.toLowerCase().includes(q)));

    root.innerHTML = `
      <div class="page-head">
        <div><h3>Clients Directory</h3><p>${list.length} customers across selected salon(s)</p></div>
        <div class="page-actions"><button class="btn btn-primary" id="addClientBtn">+ Add Client</button></div>
      </div>
      <div class="toolbar">
        <div class="search-box"><span class="s-ico">🔍</span><input id="cliSearchInput" placeholder="Search client name or phone..." value="${esc(ui.clientQuery)}" /></div>
      </div>
      <div class="card" style="padding:0;overflow:hidden;">
        <div class="table-wrap" style="border:none;border-radius:0;">
          <table>
            <thead><tr><th>Client</th><th>Phone</th><th>Salon</th><th>Visits</th><th>Total Spend</th><th>Last Visit</th><th>Action</th></tr></thead>
            <tbody>
              ${list.map((c) => `
                <tr>
                  <td><div class="row-user"><div class="avatar" style="background:var(--plum)">${initials(c.name)}</div><div><div class="cell-title">${esc(c.name)}</div>${c.note ? `<div class="cell-sub">${esc(c.note)}</div>` : ''}</div></div></td>
                  <td>${esc(c.phone || '—')}</td>
                  <td>${esc(salonName(c.salonId))}</td>
                  <td><span class="badge b-plum">${c.visits}</span></td>
                  <td><strong>${fmtMoney(c.spend)}</strong></td>
                  <td>${esc(c.lastVisit)}</td>
                  <td><button class="btn btn-outline btn-sm" data-edit-cli="${c.id}">Edit</button></td>
                </tr>
              `).join('') || '<tr><td colspan="7" style="text-align:center;padding:26px;color:var(--muted);">No clients found.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>
    `;
    root.querySelector('#addClientBtn').addEventListener('click', () => openClientModal(null));
    root.querySelector('#cliSearchInput').addEventListener('input', (e) => { ui.clientQuery = e.target.value; renderClients(root); });
    root.querySelectorAll('[data-edit-cli]').forEach((b) => b.addEventListener('click', () => openClientModal(byId(state.clients, b.dataset.editCli))));
  }

  function openClientModal(existing) {
    openModal(`
      <div class="modal-head"><div><h4>${existing ? 'Edit client' : 'Add client'}</h4></div><button class="icon-btn" data-close-modal>✕</button></div>
      <div class="modal-body">
        <div class="field"><label>Full name</label><input id="mcName" value="${esc(existing?.name || '')}" /></div>
        <div class="form-row">
          <div class="field"><label>Phone</label><input id="mcPhone" value="${esc(existing?.phone || '')}" /></div>
          <div class="field"><label>Salon</label><select id="mcSalon">${state.salons.map((s) => `<option value="${s.id}" ${existing?.salonId === s.id ? 'selected' : ''}>${esc(s.name)}</option>`).join('')}</select></div>
        </div>
        <div class="field"><label>Notes</label><textarea id="mcNote" rows="2">${esc(existing?.note || '')}</textarea></div>
      </div>
      <div class="modal-foot">
        <button class="btn btn-outline" data-close-modal>Cancel</button>
        <button class="btn btn-primary" id="mcSave">${existing ? 'Save' : 'Add client'}</button>
      </div>
    `, (box) => {
      box.querySelector('#mcSave').addEventListener('click', () => {
        const name = box.querySelector('#mcName').value.trim();
        if (!name) return toast('Enter client name.');
        const data = { name, phone: box.querySelector('#mcPhone').value.trim(), salonId: box.querySelector('#mcSalon').value, note: box.querySelector('#mcNote').value.trim() };
        if (existing) Object.assign(existing, data);
        else state.clients.unshift({ id: uid('c'), visits: 0, spend: 0, lastVisit: todayKey(), ...data });
        saveState(); closeModal(); toast('Client saved.'); renderPage();
      });
    });
  }

  /* ===================== 5. STAFF ===================== */
  function renderStaff(root) {
    const q = ui.staffQuery.toLowerCase();
    const list = state.staff.filter((s) => {
      if (!matchSalon(s)) return false;
      const busy = state.bookings.some((b) => b.staffId === s.id && b.dateKey === todayKey() && b.status === 'inService');
      if (ui.staffFilter === 'free' && (!s.onDuty || busy)) return false;
      if (ui.staffFilter === 'busy' && !busy) return false;
      if (ui.staffFilter === 'off' && s.onDuty) return false;
      if (q && !`${s.name} ${s.role} ${salonName(s.salonId)}`.toLowerCase().includes(q)) return false;
      return true;
    });

    root.innerHTML = `
      <div class="page-head">
        <div><h3>Staff Management</h3><p>Compact admin directory · live duty toggle & next free slots</p></div>
        <div class="page-actions"><button class="btn btn-primary" id="addStaffBtn">+ Add Staff</button></div>
      </div>
      <div class="toolbar">
        <div class="search-box"><span class="s-ico">🔍</span><input id="stSearchInput" placeholder="Search staff name, role or salon..." value="${esc(ui.staffQuery)}" /></div>
        <div class="pill-bar">
          ${['all', 'free', 'busy', 'off'].map((f) => `<button class="pill ${ui.staffFilter === f ? 'active' : ''}" data-stf="${f}">${f[0].toUpperCase() + f.slice(1)}</button>`).join('')}
        </div>
      </div>
      <div class="staff-grid">
        ${list.map((s) => {
          const busy = state.bookings.find((b) => b.staffId === s.id && b.dateKey === todayKey() && b.status === 'inService');
          const nx = s.onDuty ? nextFreeSlot(s.id, todayKey(), 30) : null;
          const served = state.bookings.filter((b) => b.staffId === s.id && b.status === 'completed').length;
          const upcoming = state.bookings.filter((b) => b.staffId === s.id && isActiveStatus(b.status)).length;
          const sales = state.invoices.filter((i) => i.isPaid && i.staffId === s.id).reduce((a, b) => a + b.total, 0);
          return `
            <div class="staff-card">
              <div class="staff-top">
                <div class="avatar" style="background:${s.onDuty ? s.color : '#9B8CA2'};width:46px;height:46px;">
                  ${initials(s.name)}
                  <span class="status-dot" style="background:${!s.onDuty ? '#9B8CA2' : busy ? '#C98B7C' : '#16865B'}"></span>
                </div>
                <div style="flex:1;min-width:0;">
                  <div style="display:flex;align-items:center;gap:6px;flex-wrap:wrap;">
                    <span class="cell-title">${esc(s.name)}</span>
                    <span class="badge ${!s.onDuty ? 'b-muted' : busy ? 'b-gold' : 'b-ok'}">${!s.onDuty ? 'Off duty' : busy ? 'Busy' : 'Free now'}</span>
                  </div>
                  <div class="cell-sub">${esc(s.role)} · ${esc(salonName(s.salonId))}</div>
                  <div class="cell-sub">${esc(s.phone)}</div>
                </div>
                <label class="switch" title="Toggle duty"><input type="checkbox" ${s.onDuty ? 'checked' : ''} data-duty="${s.id}" /><span class="slider"></span></label>
              </div>
              <div class="staff-metrics">
                <div><strong>${served}</strong><span>Served</span></div>
                <div><strong>${upcoming}</strong><span>Active</span></div>
                <div><strong style="color:var(--plum)">${fmtMoney(sales)}</strong><span>Sales</span></div>
              </div>
              <div class="card-foot">
                <span class="cell-sub" style="font-weight:600;color:${nx !== null ? 'var(--ok)' : 'var(--muted)'}">${nx !== null ? `Next free: ${fmtTime(nx)}` : 'Off today'}</span>
                <div style="display:flex;gap:6px;">
                  <button class="btn btn-outline btn-sm" data-edit-st="${s.id}">Edit</button>
                  <button class="btn btn-soft btn-sm" ${!s.onDuty ? 'disabled' : ''} data-book-st="${s.id}">Book</button>
                </div>
              </div>
            </div>
          `;
        }).join('') || '<div class="card" style="grid-column:1/-1;text-align:center;color:var(--muted);">No matching staff found.</div>'}
      </div>
    `;

    root.querySelector('#addStaffBtn').addEventListener('click', () => openStaffModal(null));
    root.querySelector('#stSearchInput').addEventListener('input', (e) => { ui.staffQuery = e.target.value; renderStaff(root); });
    root.querySelectorAll('[data-stf]').forEach((b) => b.addEventListener('click', () => { ui.staffFilter = b.dataset.stf; renderStaff(root); }));
    root.querySelectorAll('[data-duty]').forEach((cb) => cb.addEventListener('change', () => {
      const s = byId(state.staff, cb.dataset.duty);
      s.onDuty = cb.checked; saveState(); toast(`${s.name} marked ${s.onDuty ? 'On duty' : 'Off duty'}.`); renderPage();
    }));
    root.querySelectorAll('[data-edit-st]').forEach((b) => b.addEventListener('click', () => openStaffModal(byId(state.staff, b.dataset.editSt))));
    root.querySelectorAll('[data-book-st]').forEach((b) => b.addEventListener('click', () => openBookingModal(b.dataset.bookSt)));
  }

  function openStaffModal(existing) {
    openModal(`
      <div class="modal-head"><div><h4>${existing ? 'Edit staff' : 'Add staff member'}</h4></div><button class="icon-btn" data-close-modal>✕</button></div>
      <div class="modal-body">
        <div class="field"><label>Name</label><input id="msName" value="${esc(existing?.name || '')}" /></div>
        <div class="form-row">
          <div class="field"><label>Role</label><select id="msRole">${ROLE_PRESETS.map((r) => `<option ${existing?.role === r ? 'selected' : ''}>${r}</option>`).join('')}</select></div>
          <div class="field"><label>Salon</label><select id="msSalon">${state.salons.map((s) => `<option value="${s.id}" ${existing?.salonId === s.id ? 'selected' : ''}>${esc(s.name)}</option>`).join('')}</select></div>
        </div>
        <div class="field"><label>Phone</label><input id="msPhone" value="${esc(existing?.phone || '')}" /></div>
      </div>
      <div class="modal-foot">
        <button class="btn btn-outline" data-close-modal>Cancel</button>
        <button class="btn btn-primary" id="msSave">${existing ? 'Save' : 'Add to team'}</button>
      </div>
    `, (box) => {
      box.querySelector('#msSave').addEventListener('click', () => {
        const name = box.querySelector('#msName').value.trim();
        if (!name) return toast('Enter staff name.');
        const data = { name, role: box.querySelector('#msRole').value, salonId: box.querySelector('#msSalon').value, phone: box.querySelector('#msPhone').value.trim() };
        if (existing) Object.assign(existing, data);
        else state.staff.push({ id: uid('st'), color: STAFF_COLORS[state.staff.length % STAFF_COLORS.length], onDuty: true, ...data });
        saveState(); closeModal(); toast('Staff saved.'); renderPage();
      });
    });
  }

  /* ===================== 6. SERVICES, COMBOS & OFFERS ===================== */
  function renderServices(root) {
    const cats = ['All', ...allCategories()];
    const q = ui.serviceQuery.toLowerCase();
    const list = state.services.filter((s) => {
      if (ui.serviceCategory !== 'All' && s.category !== ui.serviceCategory) return false;
      if (q && !`${s.name} ${s.category} ${s.note}`.toLowerCase().includes(q)) return false;
      return true;
    });

    root.innerHTML = `
      <div class="page-head">
        <div><h3>Services, Combos & Offers</h3><p>${state.services.length} items · edit prices, % OFF & exact durations</p></div>
        <div class="page-actions"><button class="btn btn-primary" id="addSvcBtn">+ Add Service / Offer</button></div>
      </div>
      <div class="toolbar">
        <div class="search-box"><span class="s-ico">🔍</span><input id="svcSearchInput" placeholder="Search haircut, facial, combo, offer..." value="${esc(ui.serviceQuery)}" /></div>
      </div>
      <div class="pill-bar" style="margin-bottom:14px;">
        ${cats.map((c) => `<button class="pill ${ui.serviceCategory === c ? 'active' : ''}" data-scat="${esc(c)}">${esc(c)}</button>`).join('')}
      </div>
      <div class="service-grid">
        ${list.map((s) => {
          const isOffer = s.offerPercent > 0;
          return `
            <div class="service-card">
              <div class="service-top">
                <div class="service-icon ${isOffer || s.category === 'Combos' ? 'offer' : ''}">${isOffer ? '🏷️' : s.category === 'Combos' ? '✨' : '✂️'}</div>
                <div style="flex:1;min-width:0;">
                  <div class="cell-title">${esc(s.name)}</div>
                  ${s.note ? `<div class="cell-sub">${esc(s.note)}</div>` : ''}
                </div>
                ${isOffer ? `<span class="badge b-gold-solid">${s.offerPercent}% OFF</span>` : `<strong style="font-size:16px;color:var(--plum)">${fmtMoney(s.price)}</strong>`}
              </div>
              <div class="service-tags">
                <span class="badge b-plum">⏱ ${fmtDur(s.durationMin)}</span>
                <span class="badge b-muted">${esc(s.category)}</span>
                ${s.validUntil ? `<span class="badge b-gold">Till ${esc(s.validUntil)}</span>` : ''}
              </div>
              <div class="card-foot">
                <span class="cell-sub">Auto-frees staff after ${s.durationMin}m</span>
                <button class="btn btn-outline btn-sm" data-edit-svc="${s.id}">Edit</button>
              </div>
            </div>
          `;
        }).join('') || '<div class="card" style="grid-column:1/-1;text-align:center;color:var(--muted);">No services found.</div>'}
      </div>
    `;

    root.querySelector('#addSvcBtn').addEventListener('click', () => openServiceModal(null));
    root.querySelector('#svcSearchInput').addEventListener('input', (e) => { ui.serviceQuery = e.target.value; renderServices(root); });
    root.querySelectorAll('[data-scat]').forEach((b) => b.addEventListener('click', () => { ui.serviceCategory = b.dataset.scat; renderServices(root); }));
    root.querySelectorAll('[data-edit-svc]').forEach((b) => b.addEventListener('click', () => openServiceModal(byId(state.services, b.dataset.editSvc))));
  }

  function openServiceModal(existing) {
    let isOffer = Boolean(existing?.offerPercent > 0);
    openModal(`
      <div class="modal-head"><div><h4>${existing ? 'Edit service' : 'Add service or offer'}</h4><p>Staff slots auto-open right after the duration ends</p></div><button class="icon-btn" data-close-modal>✕</button></div>
      <div class="modal-body">
        <div class="field"><label>Service / combo name</label><input id="svName" value="${esc(existing?.name || '')}" placeholder="e.g. Haircut + Beard + D-tan" /></div>
        <div class="form-row">
          <div class="field"><label>Category</label><input id="svCat" list="catDatalist" value="${esc(existing?.category || 'Hair')}" /><datalist id="catDatalist">${allCategories().map((c) => `<option value="${esc(c)}">`).join('')}</datalist></div>
          <div class="field"><label>Duration (minutes)</label><input id="svDur" type="number" value="${existing?.durationMin || 30}" /></div>
        </div>
        <div class="field">
          <label>Pricing type</label>
          <div class="chip-picker">
            <button type="button" class="chip-pick ${!isOffer ? 'active' : ''}" id="svModeFixed">Fixed price (₹)</button>
            <button type="button" class="chip-pick ${isOffer ? 'active' : ''}" id="svModePct">Offer (% OFF)</button>
          </div>
        </div>
        <div class="form-row">
          <div class="field"><label>Price (₹)</label><input id="svPrice" type="number" value="${existing?.price || ''}" placeholder="599" /></div>
          <div class="field" id="svPctWrap" style="${isOffer ? '' : 'opacity:0.45'}"><label>Discount (% OFF)</label><input id="svPct" type="number" value="${existing?.offerPercent || ''}" placeholder="30" /></div>
        </div>
        <div class="form-row">
          <div class="field"><label>Details / freebie note</label><input id="svNote" value="${esc(existing?.note || '')}" placeholder="Free eyebrow threading" /></div>
          <div class="field"><label>Offer valid till</label><input id="svValid" value="${esc(existing?.validUntil || '')}" placeholder="10 Jan" /></div>
        </div>
      </div>
      <div class="modal-foot">
        ${existing ? `<button class="btn btn-danger" id="svDel" style="margin-right:auto">Delete</button>` : ''}
        <button class="btn btn-outline" data-close-modal>Cancel</button>
        <button class="btn btn-primary" id="svSave">${existing ? 'Save changes' : 'Add service'}</button>
      </div>
    `, (box) => {
      const toggleMode = (pct) => {
        isOffer = pct;
        box.querySelector('#svModeFixed').classList.toggle('active', !pct);
        box.querySelector('#svModePct').classList.toggle('active', pct);
        box.querySelector('#svPctWrap').style.opacity = pct ? '1' : '0.45';
      };
      box.querySelector('#svModeFixed').addEventListener('click', () => toggleMode(false));
      box.querySelector('#svModePct').addEventListener('click', () => toggleMode(true));
      box.querySelector('#svDel')?.addEventListener('click', () => {
        state.services = state.services.filter((x) => x.id !== existing.id);
        saveState(); closeModal(); toast('Service removed.'); renderPage();
      });
      box.querySelector('#svSave').addEventListener('click', () => {
        const name = box.querySelector('#svName').value.trim();
        if (!name) return toast('Enter service name.');
        const data = {
          name,
          category: box.querySelector('#svCat').value.trim() || 'Hair',
          durationMin: Math.max(5, Number(box.querySelector('#svDur').value) || 30),
          price: Number(box.querySelector('#svPrice').value) || 0,
          offerPercent: isOffer ? Math.min(99, Math.max(0, Number(box.querySelector('#svPct').value) || 0)) : 0,
          note: box.querySelector('#svNote').value.trim(),
          validUntil: box.querySelector('#svValid').value.trim(),
        };
        if (existing) Object.assign(existing, data);
        else state.services.push({ id: uid('sv'), ...data });
        saveState(); closeModal(); toast('Service saved.'); renderPage();
      });
    });
  }

  /* ===================== 7. BILLING & RECEIPTS ===================== */
  function renderBilling(root) {
    const list = state.invoices.filter((i) => matchSalon(i) && (ui.billFilter === 'all' || (ui.billFilter === 'paid' ? i.isPaid : !i.isPaid)));
    const paidSum = state.invoices.filter((i) => i.isPaid && matchSalon(i)).reduce((a, b) => a + b.total, 0);
    const dueSum = state.invoices.filter((i) => !i.isPaid && matchSalon(i)).reduce((a, b) => a + b.total, 0);

    root.innerHTML = `
      <div class="page-head">
        <div><h3>Billing & Invoices</h3><p>Collected: <strong>${fmtMoney(paidSum)}</strong> · Pending: <strong style="color:var(--danger)">${fmtMoney(dueSum)}</strong></p></div>
      </div>
      <div class="toolbar">
        <div class="pill-bar">
          ${['all', 'unpaid', 'paid'].map((f) => `<button class="pill ${ui.billFilter === f ? 'active' : ''}" data-bf="${f}">${f[0].toUpperCase() + f.slice(1)}</button>`).join('')}
        </div>
      </div>
      <div class="card" style="padding:0;overflow:hidden;">
        <div class="table-wrap" style="border:none;border-radius:0;">
          <table>
            <thead><tr><th>Invoice</th><th>Client</th><th>Salon</th><th>Items</th><th>Amount</th><th>Status</th><th>Action</th></tr></thead>
            <tbody>
              ${list.map((inv) => `
                <tr>
                  <td><strong>#${inv.no}</strong><div class="cell-sub">${esc(inv.dateKey)}</div></td>
                  <td>${esc(clientName(inv.clientId))}</td>
                  <td>${esc(salonName(inv.salonId))}</td>
                  <td>${esc(inv.items.map((x) => x.name).join(' + '))}</td>
                  <td><strong>${fmtMoney(inv.total)}</strong></td>
                  <td>${inv.isPaid ? `<span class="badge b-ok">Paid · ${esc(inv.method)}</span>` : '<span class="badge b-danger">Unpaid</span>'}</td>
                  <td>${inv.isPaid ? `<button class="btn btn-outline btn-sm" data-rcpt="${inv.id}">Receipt</button>` : `<button class="btn btn-primary btn-sm" data-pay="${inv.id}">Collect</button>`}</td>
                </tr>
              `).join('') || '<tr><td colspan="7" style="text-align:center;padding:26px;color:var(--muted);">No invoices found.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>
    `;
    root.querySelectorAll('[data-bf]').forEach((b) => b.addEventListener('click', () => { ui.billFilter = b.dataset.bf; renderBilling(root); }));
    root.querySelectorAll('[data-pay]').forEach((b) => b.addEventListener('click', () => openCollectModal(byId(state.invoices, b.dataset.pay))));
    root.querySelectorAll('[data-rcpt]').forEach((b) => b.addEventListener('click', () => openReceiptModal(byId(state.invoices, b.dataset.rcpt))));
  }

  function openCollectModal(inv) {
    let method = 'UPI';
    openModal(`
      <div class="modal-head"><div><h4>Collect Payment · #${inv.no}</h4><p>${esc(clientName(inv.clientId))} · ${fmtMoney(inv.total)}</p></div><button class="icon-btn" data-close-modal>✕</button></div>
      <div class="modal-body">
        <div class="chip-picker">
          ${['UPI', 'Cash', 'Card'].map((m) => `<button type="button" class="chip-pick ${m === method ? 'active' : ''}" data-pm="${m}">${m}</button>`).join('')}
        </div>
      </div>
      <div class="modal-foot">
        <button class="btn btn-outline" data-close-modal>Cancel</button>
        <button class="btn btn-primary" id="colSave">Mark Paid (${fmtMoney(inv.total)})</button>
      </div>
    `, (box) => {
      box.querySelectorAll('[data-pm]').forEach((btn) => btn.addEventListener('click', () => {
        method = btn.dataset.pm;
        box.querySelectorAll('[data-pm]').forEach((x) => x.classList.toggle('active', x.dataset.pm === method));
      }));
      box.querySelector('#colSave').addEventListener('click', () => {
        inv.isPaid = true; inv.method = method; saveState(); closeModal(); toast(`Invoice #${inv.no} marked paid (${method}).`); renderPage();
      });
    });
  }

  function openReceiptModal(inv) {
    openModal(`
      <div class="modal-head"><div><h4>Invoice Receipt #${inv.no}</h4></div><button class="icon-btn" data-close-modal>✕</button></div>
      <div class="modal-body">
        <div class="receipt-box">
          <img src="assets/findmystyle_logo.png" alt="FindMyStyle" />
          <div style="font-weight:800;font-size:15px;">${esc(salonName(inv.salonId))}</div>
          <div class="cell-sub">Receipt #${inv.no} · ${esc(inv.dateKey)} · ${inv.isPaid ? `PAID (${esc(inv.method)})` : 'UNPAID'}</div>
          <div class="receipt-lines">
            <div class="receipt-line"><span>Client</span><strong>${esc(clientName(inv.clientId))}</strong></div>
            <div class="receipt-line"><span>Stylist</span><span>${esc(staffName(inv.staffId))}</span></div>
            ${inv.items.map((x) => `<div class="receipt-line"><span>${esc(x.name)}</span><span>${fmtMoney(x.price)}</span></div>`).join('')}
          </div>
          <div class="receipt-total"><span>Total</span><span>${fmtMoney(inv.total)}</span></div>
        </div>
      </div>
      <div class="modal-foot">
        <button class="btn btn-outline" data-close-modal>Close</button>
        <button class="btn btn-primary" onclick="window.print()">Print Receipt</button>
      </div>
    `);
  }

  /* ===================== 8. SETTINGS ===================== */
  function renderSettings(root) {
    const s = state.settings;
    root.innerHTML = `
      <div class="page-head"><div><h3>Platform Settings</h3><p>Global configuration for FindMyStyle Super Admin</p></div></div>
      <div class="grid-2">
        <div class="card">
          <h4 style="margin-bottom:14px;">Platform Configuration</h4>
          <div class="field"><label>Platform Brand Name</label><input id="setBrand" value="${esc(s.platformName)}" /></div>
          <div class="field"><label>Standard Operating Hours</label><input id="setHours" value="${esc(s.hours)}" /></div>
          <div class="form-row">
            <div class="field"><label>Platform Commission (%)</label><input id="setComm" type="number" value="${s.commissionPct}" /></div>
            <div class="field"><label>Default GST (%)</label><input id="setGst" type="number" value="${s.gstPct}" /></div>
          </div>
          <div style="display:flex;align-items:center;justify-content:space-between;margin:10px 0 18px;">
            <div><strong>Enable GST on receipts</strong><div class="cell-sub">Show tax breakdown line on printed invoices</div></div>
            <label class="switch"><input id="setGstOn" type="checkbox" ${s.gstEnabled ? 'checked' : ''} /><span class="slider"></span></label>
          </div>
          <button class="btn btn-primary" id="saveSettingsBtn">Save Settings</button>
        </div>

        <div class="card">
          <h4 style="margin-bottom:14px;">Data & Maintenance</h4>
          <p class="cell-sub" style="margin-bottom:16px;">All demo data is stored locally in your browser via <code>localStorage</code> so you can test adding salons, bookings, extending slots, and offers offline.</p>
          <div style="display:flex;flex-direction:column;gap:10px;">
            <button class="btn btn-soft" id="exportJsonBtn">⬇ Export Platform Snapshot (JSON)</button>
            <button class="btn btn-danger" id="resetDemoBtn">↻ Reset Demo Data</button>
          </div>
        </div>
      </div>
    `;
    root.querySelector('#saveSettingsBtn').addEventListener('click', () => {
      state.settings.platformName = root.querySelector('#setBrand').value.trim() || 'FindMyStyle';
      state.settings.hours = root.querySelector('#setHours').value.trim();
      state.settings.commissionPct = Number(root.querySelector('#setComm').value) || 0;
      state.settings.gstPct = Number(root.querySelector('#setGst').value) || 18;
      state.settings.gstEnabled = root.querySelector('#setGstOn').checked;
      saveState(); toast('Platform settings saved.');
    });
    root.querySelector('#exportJsonBtn').addEventListener('click', () => {
      const blob = new Blob([JSON.stringify(state, null, 2)], { type: 'application/json' });
      const a = document.createElement('a');
      a.href = URL.createObjectURL(blob);
      a.download = `findmystyle-super-admin-${todayKey()}.json`;
      a.click();
      toast('Snapshot downloaded!');
    });
    root.querySelector('#resetDemoBtn').addEventListener('click', () => {
      if (!confirm('Reset all demo salons, bookings, staff, services & invoices?')) return;
      state = createSeedState();
      state.loggedIn = true;
      saveState(); toast('Demo data reset.'); renderPage();
    });
  }

  /* ===================== WIRE EVENTS ===================== */
  document.getElementById('togglePwBtn').addEventListener('click', () => {
    const inp = document.getElementById('loginPassword');
    inp.type = inp.type === 'password' ? 'text' : 'password';
  });
  document.getElementById('forgotPwBtn').addEventListener('click', () => toast('Demo mode: click Explore demo console or use pre-filled credentials.'));
  document.getElementById('loginForm').addEventListener('submit', (e) => {
    e.preventDefault();
    const em = document.getElementById('loginEmail').value.trim();
    state.adminEmail = em || 'admin@findmystyle.app';
    state.adminName = em ? em.split('@')[0].replace(/[._-]+/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase()) : 'Super Admin';
    state.loggedIn = true;
    saveState(); renderAuthState();
  });
  document.getElementById('demoLoginBtn').addEventListener('click', () => {
    state.loggedIn = true; state.adminName = 'Super Admin'; saveState(); renderAuthState();
  });
  document.getElementById('logoutBtn').addEventListener('click', () => {
    state.loggedIn = false; saveState(); renderAuthState();
  });
  document.querySelectorAll('#sidebarNav .nav-item').forEach((btn) => btn.addEventListener('click', () => navigate(btn.dataset.page)));
  document.getElementById('menuToggleBtn').addEventListener('click', () => {
    document.getElementById('sidebar').classList.add('open');
    document.getElementById('sbBackdrop').classList.add('open');
  });
  document.getElementById('sbBackdrop').addEventListener('click', () => {
    document.getElementById('sidebar').classList.remove('open');
    document.getElementById('sbBackdrop').classList.remove('open');
  });
  document.getElementById('globalSalonFilter').addEventListener('change', (e) => {
    ui.salonFilter = e.target.value; renderPage();
  });
  document.getElementById('quickBookBtn').addEventListener('click', () => openBookingModal());

  renderAuthState();
})();
