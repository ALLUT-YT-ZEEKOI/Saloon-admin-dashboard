import Icon from '../components/Icon.jsx';
import { Avatar, AvatarStack, Kbd, PageHead, Progress, SegTabs, StateDot, Empty } from '../components/ui.jsx';
import { ScheduleList } from '../components/Schedule.jsx';
import { OpenPill } from '../components/Shell.jsx';
import { GuideCard } from '../components/Guide.jsx';
import { useStore } from '../store/StoreProvider.jsx';
import { useUI, useUIApi } from '../store/UIProvider.jsx';
import { useActions } from '../store/useActions.js';
import { ACTIVE, METHODS, METHOD_ICON } from '../lib/constants.js';
import { byStart, sumTotal } from '../lib/queries.js';
import { fmtDateLong, fmtTime, greeting, mins, minsAgo, money, nowMin, plural, today } from '../lib/format.js';

export default function TodayView() {
  const { q, data } = useStore();
  const { prefs, flash } = useUI();
  const ui = useUIApi();
  const A = useActions();
  const T = today();
  const n = nowMin();

  const all = q.visitsOn(T).sort(byStart);
  const live = all.filter((v) => v.status !== 'cancelled');
  const upcoming = all.filter((v) => ACTIVE.includes(v.status));
  const finished = all.filter((v) => ['completed', 'no-show', 'cancelled'].includes(v.status));
  const queue = q.waitingQueue();
  const paid = q.paidOn(T);
  const collected = sumTotal(paid);
  const doneCount = all.filter((v) => v.status === 'completed').length;
  const staffStates = q.team.map((s) => ({ s, ...q.staffNow(s) }));
  const onDuty = staffStates.filter((x) => x.state !== 'off');
  const free = staffStates.filter((x) => x.state === 'free');
  const busy = staffStates.filter((x) => x.state === 'busy');
  const tab = prefs.todayTab;
  const list = tab === 'next' ? upcoming : tab === 'done' ? finished : all;
  const empty = tab === 'next' ? 'Nothing else on the books today. Add a walk-in or book an appointment.' : tab === 'done' ? 'No finished services yet today.' : 'No appointments today yet.';
  const inChair = all.filter((v) => v.status === 'in-service').length;

  return (
    <>
      <PageHead
        eyebrow={<><span>{greeting()} · {fmtDateLong(T)}</span><span className="mobile-only"><OpenPill /></span></>}
        title="Today"
        actions={(
          <>
            <button type="button" className="btn btn-primary" data-action="walkin" aria-keyshortcuts="W" onClick={() => A.walkIn()}>
              <Icon name="plus" />Add walk-in<Kbd>W</Kbd>
            </button>
            <button type="button" className="btn btn-secondary" data-action="book" aria-keyshortcuts="B" onClick={() => A.book()}>
              <Icon name="cal" className="hide-xs" />Book appointment<Kbd>B</Kbd>
            </button>
          </>
        )}
      />

      <GuideCard />

      <section className="avail-strip" aria-labelledby="avail-h">
        <div className="avail-head">
          <strong id="avail-h">{free.length ? `${free.length} of ${onDuty.length} stylists free now` : 'All stylists are busy'}</strong>
          <a href="#staff">Staff <Icon name="right" /></a>
        </div>
        <ul className="avail-chips" role="list">
          {staffStates.map((x) => (
            <li key={x.s.id} className={`chip is-${x.state}`}>
              <Avatar name={x.s.name} hue={x.s.hue} size="xxs" status={x.state} />
              <b>{x.s.name}</b> <span>{x.short}</span>
            </li>
          ))}
        </ul>
      </section>

      <section className="kpis" aria-label="Today at a glance">
        <article className="kpi">
          <div className="kpi-top"><span className="kpi-label">Today's appointments</span><span className="kpi-ic tone-navy" aria-hidden="true"><Icon name="cal" /></span></div>
          <p className="kpi-value num">{live.length}</p>
          <Progress value={live.length ? doneCount / live.length : 0} tone="navy" size="sm" label="Share of today's appointments done" />
          <p className="kpi-sub"><b>{doneCount}</b> done · <b>{upcoming.length}</b> to go{inChair ? ` · ${inChair} in the chair` : ''}</p>
        </article>

        <article className={`kpi ${queue.length ? 'is-attn' : ''}`}>
          <div className="kpi-top"><span className="kpi-label">Waiting now</span><span className="kpi-ic tone-amber" aria-hidden="true"><Icon name="hourglass" /></span></div>
          <p className="kpi-value num">{queue.length}</p>
          <div className="kpi-foot">
            {queue.length > 0 && <AvatarStack people={queue.map((v) => ({ id: v.id, name: q.clientName(v) }))} size="xs" />}
            <p className="kpi-sub">{queue.length ? `Longest wait ${mins(minsAgo(queue[0].checkedInAt))}` : 'No one waiting'}</p>
          </div>
        </article>

        <article className="kpi">
          <div className="kpi-top"><span className="kpi-label">Stylists free</span><span className="kpi-ic tone-teal" aria-hidden="true"><Icon name="scissors" /></span></div>
          <p className="kpi-value num">{free.length}<small> / {onDuty.length}</small></p>
          <div className="kpi-foot">
            <AvatarStack people={onDuty.map((x) => ({ id: x.s.id, name: x.s.name, hue: x.s.hue, status: x.state }))} size="xs" max={5} />
            <p className="kpi-sub">{free.length ? free.map((x) => x.s.name).join(', ') : onDuty.length ? `Next free ${fmtTime(Math.min(...busy.map((x) => x.until)))}` : 'No one on duty'}</p>
          </div>
        </article>

        <article className={`kpi kpi-money ${flash.stat === 'collected' ? 'bump' : ''}`} data-stat="collected">
          <div className="kpi-top"><span className="kpi-label">Collected today</span><span className="kpi-ic tone-ok" aria-hidden="true"><Icon name="wallet" /></span></div>
          <p className="kpi-value num">{money(collected)}</p>
          <div className="kpi-methods">
            {METHODS.map((m) => {
              const sum = sumTotal(paid.filter((b) => b.method === m));
              return <span key={m} className={sum ? '' : 'is-zero'}><Icon name={METHOD_ICON[m]} />{m}<b className="num">{money(sum)}</b></span>;
            })}
          </div>
          <p className="kpi-sub">{plural(paid.length, 'paid bill')}</p>
        </article>
      </section>

      <div className="today-grid">
        <section className="panel schedule-panel" aria-labelledby="sched-h">
          <div className="panel-head">
            <div>
              <h2 id="sched-h">Today's schedule</h2>
              <p className="panel-meta">{plural(upcoming.length, 'client')} still to see</p>
            </div>
            <SegTabs
              label="Filter schedule"
              value={tab}
              onChange={(v) => ui.setPref('todayTab', v)}
              options={[{ value: 'next', label: 'Up next', count: upcoming.length }, { value: 'done', label: 'Done', count: finished.length }, { value: 'all', label: 'All', count: all.length }]}
            />
          </div>
          <ScheduleList list={list} empty={empty} />
        </section>

        <aside className="today-aside">
          <section className="panel queue-panel" aria-labelledby="queue-h">
            <div className="panel-head">
              <div><h2 id="queue-h">Waiting queue</h2><p className="panel-meta">First come, first served</p></div>
              <span className={`count-badge num ${queue.length ? 'is-on' : ''}`} aria-label={`${plural(queue.length, 'client')} waiting`}>{queue.length}</span>
            </div>
            {queue.length ? (
              <ol className="queue" role="list">
                {queue.map((v, i) => {
                  let who;
                  if (v.staffId) {
                    const ivs = q.busyIntervals(v.staffId, T);
                    const mine = ivs.find((iv) => iv.v.id === v.id);
                    const sn = q.staffNow(q.staffBy(v.staffId));
                    who = `for ${q.staffName(v.staffId)} · ${sn.state === 'free' ? 'free now' : `est. ${fmtTime(mine ? mine.s : n)}`}`;
                  } else {
                    who = `Any stylist · ${free.length ? `${free.length} free now` : 'none free yet'}`;
                  }
                  const w = minsAgo(v.checkedInAt);
                  return (
                    <li key={v.id} className={`q-item ${flash.visit === v.id ? 'flash' : ''} ${w >= 20 ? 'is-long' : ''}`} data-visit={v.id}>
                      <span className="q-pos num" aria-hidden="true">{i + 1}</span>
                      <div className="q-main">
                        <button type="button" className="q-name" data-action="open-visit" onClick={() => A.openVisit(v.id)}>{q.clientName(v)}</button>
                        <span className="q-meta">{q.servicesText(v.services)} · {who}</span>
                        <span className="q-wait"><Icon name="clock" />Waiting {w < 1 ? 'just now' : mins(w)}</span>
                      </div>
                      <button type="button" className="btn btn-row btn-secondary q-act" data-action="start" onClick={() => A.start(v.id)}>
                        <Icon name="chair" />Start<span className="sr-only"> service for {q.clientName(v)}</span>
                      </button>
                    </li>
                  );
                })}
              </ol>
            ) : (
              <Empty small>No one is waiting. Walk-ins you add appear here.</Empty>
            )}
          </section>

          <section className="panel staff-panel" aria-labelledby="staff-h">
            <div className="panel-head">
              <div><h2 id="staff-h">Staff availability</h2><p className="panel-meta">{free.length} free · {busy.length} with clients</p></div>
              <a href="#staff" className="link-btn">View all</a>
            </div>
            <ul className="staff-list" role="list">
              {staffStates.map((x) => {
                const cur = x.visit;
                const pct = cur ? Math.min(1, (n - cur.start) / Math.max(1, q.duration(cur))) : 0;
                return (
                  <li key={x.s.id} className={`staff-item is-${x.state}`} style={{ '--hue': x.s.hue }}>
                    <Avatar name={x.s.name} hue={x.s.hue} status={x.state} />
                    <div className="si-main">
                      <div className="si-top"><strong>{x.s.name}</strong><StateDot state={x.state}>{x.label}</StateDot></div>
                      <p className="si-detail">{x.detail}</p>
                      {cur && <Progress value={pct} tone="hue" size="sm" label={`${x.s.name}'s current service progress`} />}
                    </div>
                  </li>
                );
              })}
            </ul>
          </section>
        </aside>
      </div>
    </>
  );
}
