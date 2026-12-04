# Vee One · Salon Management (React)

Front-desk app for Vishnu's Unisex Beauty Salon, Attingal. React 19 + Vite, no other runtime dependencies.

```bash
npm install
npm run dev      # http://localhost:5173
npm run build    # outputs dist/ (opens from any folder or sub-path)
npm run preview  # serves dist/ on http://localhost:4173
```

**No server needed:** after `npm run build`, double-click `dist/index.html` to open the app straight from disk.


## Structure

| Folder | What lives there |
| --- | --- |
| `src/lib` | Plain JS: formatting, constants, demo seed, queries (scheduling, clash checks, next slot), mutations |
| `src/store` | `StoreProvider` (data + localStorage), `UIProvider` (route, pop-up stack, toasts), `useActions` (every front-desk action) |
| `src/components` | Icon, Select (custom dropdown), Calendar, DatePicker, ClientCombobox, Popover, Dialog, Shell, Schedule rows |
| `src/modals` | Walk-in, Booking, Finish & bill, Collect payment, Receipt, Visit, Client, Add client, Stylist chooser, Confirm |
| `src/views` | Today, Appointments, Clients, Staff, Billing |
| `src/styles` | `base` (tokens, type, buttons), `shell`, `components`, `views`, `modals` |

Data is stored in the browser under `v1-salon-react:data`. **Reset demo data** (sidebar or Staff page) rebuilds a demo day around the current time.

Keyboard: `W` add walk-in · `B` book appointment · `/` search clients · `1`–`5` switch screens · `Esc` closes pop-ups.
