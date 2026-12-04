import { useEffect, useRef, useState } from 'react';
import Icon from '../components/Icon.jsx';
import Calendar from '../components/Calendar.jsx';
import DatePicker from '../components/DatePicker.jsx';
import Select from '../components/Select.jsx';
import { Avatar, Kbd, PageHead, SegTabs } from '../components/ui.jsx';
import { ScheduleList } from '../components/Schedule.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUI, useUIApi } from '../store/UIProvider.jsx';
import { useActions } from '../store/useActions.js';
import { ACTIVE, CLOSE_MIN, OPEN_MIN, SLOT_STEP } from '../lib/constants.js';
import { byStart } from '../lib/queries.js';
import { addDays, fmtDateLong, fmtDateShort, fmtHour, fmtTime, nowMin, parseKey, plural, relDay, today, WD, firstName } from '../lib/format.js';

const HOUR = 76; // px per hour in the day grid

export default function AppointmentsView() {
  const { q, data } = useStore();
  const { prefs } = useUI();
  const ui = useUIApi();
  const A = useActions();
  const d = prefs.apptDate;
  const T = today();
  const setDate = (k) => ui.setPref('apptDate', k);

  const dayVisits = q.visitsOn(d).sort(byStart);
  const list = dayVisits.filter((v) => prefs.apptStaff === 'all' || v.staffId === prefs.apptStaff);
  const counts = {
    booked: dayVisits.filter((v) => ACTIVE.includes(v.status)).length,
    done: dayVisits.filter((v) => v.status === 'completed').length,
    cancelled: dayVisits.filter((v) => ['cancelled', 'no-show'].includes(v.status)).length,
  };
  const marks = (k) => q.visitsOn(k).filter((v) => ACTIVE.includes(v.status) || v.status === 'completed').length;
  const staffCount = (id) => dayVisits.filter((v) => v.staffId === id && !['cancelled', 'no-show'].includes(v.status)).length;

  const staffOptions = [
    { value: 'all', label: 'All stylists', icon: 'users' },
    ...q.team.map((s) => ({ value: s.id, label: s.name, sub: q.isOff(s, d) ? 'Off this day' : s.role, avatar: { name: s.name, hue: s.hue }, meta: String(staffCount(s.id)) })),
  ];

  const weekStart = addDays(d, -parseKey(d).getDay());
  const week = Array.from({ length: 7 }, (_, i) => addDays(weekStart, i));
  const title = relDay(d) === fmtDateShort(d) ? fmtDateLong(d) : `${relDay(d)} · ${fmtDateLong(d)}`;

  return (
    <>
      <PageHead
        title="Appointments"
        sub="Plan any day, see who is booked with whom, and spot free time."
        actions={(
          <button type="button" className="btn btn-primary" data-action="book" aria-keyshortcuts="B" onClick={() => A.book({ date: d })}>
            <Icon name="plus" />Book appointment<Kbd>B</Kbd>
          </button>
        )}
      />

      <div className="appt-layout">
        <aside className="appt-rail" aria-label="Choose a day and stylist">
          <div className="panel rail-cal">
            <Calendar value={d} onChange={setDate} marks={marks} label="Appointments calendar" compact />
          </div>
          <div className="panel rail-staff">
            <p className="rail-title">Stylists</p>
            <ul role="list">
              <li>
                <button type="button" className="rail-item" aria-pressed={prefs.apptStaff === 'all'} onClick={() => ui.setPref('apptStaff', 'all')}>
                  <span className="rail-dot all" aria-hidden="true"><Icon name="users" /></span>
                  <span className="rail-name">All stylists</span>
                  <span className="rail-count num">{dayVisits.filter((v) => !['cancelled', 'no-show'].includes(v.status)).length}</span>
                </button>
              </li>
              {q.team.map((s) => (
                <li key={s.id}>
                  <button type="button" className="rail-item" aria-pressed={prefs.apptStaff === s.id} onClick={() => ui.setPref('apptStaff', s.id)} style={{ '--hue': s.hue }}>
                    <Avatar name={s.name} hue={s.hue} size="xs" />
                    <span className="rail-name">{s.name}{q.isOff(s, d) && <small>Off</small>}</span>
                    <span className="rail-count num">{staffCount(s.id)}</span>
                  </button>
                </li>
              ))}
            </ul>
          </div>
          <div className="panel rail-legend" aria-label="Legend">
            <p className="rail-title">Legend</p>
            <ul role="list">
              <li><i className="lg lg-booked" />Booked</li>
              <li><i className="lg lg-waiting" />Waiting</li>
              <li><i className="lg lg-service" />In service</li>
              <li><i className="lg lg-done" />Done</li>
              <li><i className="lg lg-late" />Late</li>
            </ul>
          </div>
        </aside>

        <section className="appt-main">
          <div className="toolbar">
            <div className="day-nav">
              <button type="button" className="icon-btn bordered" data-action="ap-shift" data-n="-1" aria-label="Previous day" onClick={() => setDate(addDays(d, -1))}><Icon name="left" /></button>
              <DatePicker id="ap-date" value={d} onChange={setDate} marks={marks} ariaLabel="Date" />
              <button type="button" className="icon-btn bordered" data-action="ap-shift" data-n="1" aria-label="Next day" onClick={() => setDate(addDays(d, 1))}><Icon name="right" /></button>
              {d !== T && <button type="button" className="btn btn-ghost btn-sm" data-action="ap-today" onClick={() => setDate(T)}>Today</button>}
            </div>
            <div className="toolbar-right">
              <div className="staff-filter">
                <Select id="ap-staff" ariaLabel="Stylist" value={prefs.apptStaff} onChange={(v) => ui.setPref('apptStaff', v)} options={staffOptions} size="sm" minWidth={240} align="end" />
              </div>
              <SegTabs
                size="sm"
                label="View"
                value={prefs.apptView}
                onChange={(v) => ui.setPref('apptView', v)}
                options={[{ value: 'calendar', label: 'Calendar', icon: 'columns' }, { value: 'list', label: 'List', icon: 'list' }]}
              />
            </div>
          </div>

          <div className="week-strip" role="group" aria-label="This week">
            {week.map((k) => {
              const n = marks(k);
              return (
                <button key={k} type="button" className={`ws-day ${k === T ? 'is-today' : ''}`} aria-pressed={k === d} onClick={() => setDate(k)} aria-label={`${fmtDateLong(k)}${n ? `, ${n} booked` : ''}`}>
                  <span className="ws-wd">{WD[parseKey(k).getDay()].slice(0, 3)}</span>
                  <span className="ws-num num">{parseKey(k).getDate()}</span>
                  <span className={`ws-count ${n ? '' : 'is-zero'}`}>{n || '·'}</span>
                </button>
              );
            })}
          </div>

          <section className="panel day-panel" aria-labelledby="day-h">
            <div className="panel-head">
              <div>
                <h2 id="day-h">{title}</h2>
                <div className="day-chips">
                  {counts.booked > 0 && <span className="chip-stat tone-navy"><b className="num">{counts.booked}</b> {d >= T ? 'to come' : 'open'}</span>}
                  {counts.done > 0 && <span className="chip-stat tone-ok"><b className="num">{counts.done}</b> done</span>}
                  {counts.cancelled > 0 && <span className="chip-stat tone-muted"><b className="num">{counts.cancelled}</b> cancelled / no-show</span>}
                  {!counts.booked && !counts.done && !counts.cancelled && <span className="chip-stat tone-muted">Nothing booked yet</span>}
                </div>
              </div>
            </div>
            {prefs.apptView === 'calendar'
              ? <DayGrid date={d} visits={dayVisits} staffFilter={prefs.apptStaff} />
              : (
                <ScheduleList
                  list={list}
                  empty={prefs.apptStaff === 'all' ? 'No appointments on this day.' : `No appointments with ${q.staffName(prefs.apptStaff)} on this day.`}
                />
              )}
          </section>
        </section>
      </div>
    </>
  );
}

/** One column per stylist, hours down the side; tap an empty slot to book it. */
function DayGrid({ date, visits, staffFilter }) {
  const { q, data } = useStore();
  const A = useActions();
  const scrollRef = useRef(null);
  const [hover, setHover] = useState(null);
  const T = today();
  const n = nowMin();

  const shown = visits.filter((v) => v.status !== 'cancelled' && v.status !== 'no-show');
  let lo = OPEN_MIN, hi = CLOSE_MIN;
  shown.forEach((v) => { lo = Math.min(lo, Math.floor(v.start / 60) * 60); hi = Math.max(hi, Math.ceil(q.visitEnd(v) / 60) * 60); });
  lo = Math.max(0, lo); hi = Math.min(24 * 60, hi);
  const hours = (hi - lo) / 60;
  const y = (m) => ((m - lo) / 60) * HOUR;

  const worked = (s) => shown.some((v) => v.staffId === s.id);
  const lanes = data.staff.filter((s) => (staffFilter === 'all' ? ((!s.archived && !q.isOff(s, date)) || worked(s)) : s.id === staffFilter));
  const unassigned = shown.filter((v) => !v.staffId);
  const canBook = date >= T;

  // Open the day near the current time (today) or the first booking.
  useEffect(() => {
    const el = scrollRef.current;
    if (!el) return;
    const target = date === T && n >= lo && n <= hi ? n - 60 : (shown[0]?.start ?? OPEN_MIN) - 30;
    el.scrollTop = Math.max(0, y(target));
  }, [date]); // eslint-disable-line react-hooks/exhaustive-deps

  const slotAt = (e) => {
    const r = e.currentTarget.getBoundingClientRect();
    const m = lo + Math.floor(((e.clientY - r.top) / HOUR) * 60 / SLOT_STEP) * SLOT_STEP;
    return Math.max(lo, Math.min(hi - SLOT_STEP, m));
  };

  return (
    <div className="dg">
      {unassigned.length > 0 && (
        <p className="dg-note"><Icon name="queue" />{plural(unassigned.length, 'walk-in')} waiting for any stylist: {unassigned.map((v) => (
          <button key={v.id} type="button" className="link-btn" onClick={() => A.openVisit(v.id)}>{q.clientName(v)}</button>
        ))}</p>
      )}
      <div className="dg-scroll" ref={scrollRef} style={{ '--lanes': lanes.length || 1, '--hour': `${HOUR}px` }}>
        <div className="dg-head">
          <span className="dg-corner" aria-hidden="true"><Icon name="clock" /></span>
          {lanes.map((s) => {
            const off = q.isOff(s, date);
            const cnt = shown.filter((v) => v.staffId === s.id).length;
            return (
              <div key={s.id} className={`dg-lane-head ${off ? 'is-off' : ''}`} style={{ '--hue': s.hue }}>
                <Avatar name={s.name} hue={s.hue} size="sm" />
                <span><strong>{s.name}</strong><small>{off ? 'Off' : plural(cnt, 'client')}</small></span>
              </div>
            );
          })}
        </div>
        <div className="dg-body" style={{ height: hours * HOUR }}>
          <div className="dg-axis" aria-hidden="true">
            {Array.from({ length: hours + 1 }, (_, i) => (
              <span key={i} style={{ top: i * HOUR }}>{i < hours ? fmtHour(lo + i * 60) : ''}</span>
            ))}
          </div>
          {lanes.map((s) => {
            const off = q.isOff(s, date);
            const mine = shown.filter((v) => v.staffId === s.id);
            return (
              <div
                key={s.id}
                className={`dg-lane ${off ? 'is-off' : ''} ${canBook && !off ? 'can-book' : ''}`}
                style={{ '--hue': s.hue }}
                onMouseMove={canBook && !off ? (e) => { if (e.target === e.currentTarget) setHover({ s: s.id, m: slotAt(e) }); else setHover(null); } : undefined}
                onMouseLeave={() => setHover(null)}
                onClick={canBook && !off ? (e) => {
                  if (e.target !== e.currentTarget) return;
                  const m = slotAt(e);
                  A.book({ date, staffId: s.id, time: date === T && m < n ? undefined : m });
                } : undefined}
              >
                {lo < OPEN_MIN && <span className="dg-closed" style={{ top: 0, height: y(OPEN_MIN) }} aria-hidden="true" />}
                {hi > CLOSE_MIN && <span className="dg-closed" style={{ top: y(CLOSE_MIN), height: y(hi) - y(CLOSE_MIN) }} aria-hidden="true" />}
                {date === T && <span className="dg-past" style={{ height: Math.max(0, Math.min(y(n), y(hi))) }} aria-hidden="true" />}
                {off && <span className="dg-off-label" aria-hidden="true">Off today</span>}
                {hover?.s === s.id && (
                  <span className="dg-hover" style={{ top: y(hover.m), height: HOUR / 4 }} aria-hidden="true">
                    <Icon name="plus" />{fmtTime(hover.m)}
                  </span>
                )}
                {mine.map((v) => {
                  const st = q.statusOf(v);
                  const end = q.visitEnd(v);
                  const h = Math.max(24, y(end) - y(v.start) - 3);
                  return (
                    <button
                      key={v.id}
                      type="button"
                      className={`dg-block is-${st.cls} ${h < 44 ? 'is-short' : ''}`}
                      data-visit={v.id}
                      style={{ top: y(v.start) + 1, height: h }}
                      onClick={() => A.openVisit(v.id)}
                      aria-label={`${fmtTime(v.start)} ${q.clientName(v)}, ${q.servicesText(v.services)}, ${st.text}`}
                    >
                      <span className="b-name">{h < 44 ? firstName(q.clientName(v)) : q.clientName(v)}</span>
                      <span className="b-time num">{fmtTime(v.start)}{h >= 44 && ` – ${fmtTime(end)}`}</span>
                      {h >= 66 && <span className="b-svc">{q.servicesText(v.services)}</span>}
                      {h >= 88 && <span className="b-status">{st.label}</span>}
                    </button>
                  );
                })}
              </div>
            );
          })}
          {date === T && n >= lo && n <= hi && (
            <div className="dg-now" style={{ top: y(n) }} aria-hidden="true"><span>{fmtTime(n)}</span></div>
          )}
        </div>
      </div>
      {canBook && <p className="dg-hint"><Icon name="info" />Tap an empty space in a stylist’s column to book that time.</p>}
    </div>
  );
}
