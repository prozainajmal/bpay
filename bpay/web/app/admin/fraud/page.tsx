'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import Icon from '@/components/Icon';
import { Chips, Empty, Pill, Tabs, useUI } from '@/components/ui';
import { dateTime, time } from '@/lib/format';
import { audit, openCase, update, useStore } from '@/lib/store';
import type { State } from '@/lib/types';

const TABS = ['Alerts', 'Cases', 'Rules engine', 'Blocklist'] as const;
const SEV: Record<string, string> = { Critical: 'p-er', High: 'p-wa', Medium: 'p-in', Low: 'p-mu' };
const FIELDS = ['Amount', 'Customer city', 'Terminal', 'Method', 'Attempts in 10 min', 'Merchant category', 'Hour of day'];
const OPS = ['>', '<', '=', 'is', 'is not'];
const ACTS = ['Hold for review', 'Block', 'Require PIN', 'Alert risk team', 'Freeze customer', 'Lock terminal'];

/** Entity strings look like "C-100298 · Fatima Khan" or "T-0117 · Shifa Pharmacy". */
const entityId = (e: string) => e.split(' · ')[0];

export default function Fraud() {
  const s = useStore();
  const { confirm, toast } = useUI();
  const [tab, setTab] = useState<(typeof TABS)[number]>('Alerts');
  const [sev, setSev] = useState<'All' | 'Critical' | 'High' | 'Medium' | 'Low'>('All');
  const [showResolved, setShowResolved] = useState(false);
  const [caseSel, setCaseSel] = useState<string | null>(null);
  const [note, setNote] = useState('');
  const [rb, setRb] = useState({ f1: 'Amount', o1: '>', v1: '15000', f2: 'Customer city', o2: 'is not', v2: 'Lahore', act: 'Hold for review', name: '' });
  const [test, setTest] = useState<string | null>(null);
  const [bl, setBl] = useState<keyof State['blocklist']>('Devices');
  const [blNew, setBlNew] = useState('');

  useEffect(() => {
    const c = new URLSearchParams(window.location.search).get('case');
    if (c) { setTab('Cases'); setCaseSel(c); }
  }, []);

  const alerts = s.alerts.filter((a) => (sev === 'All' || a.sev === sev) && (showResolved || a.status !== 'Resolved'));
  const cs = s.cases.find((c) => c.id === caseSel) ?? s.cases[0];

  const caseAction = async (kind: 'freeze' | 'lock' | 'suspend') => {
    const id = entityId(cs.entity);
    const labels = { freeze: ['Freeze customer Thumb Pay?', `Customer ${id} cannot pay by thumb until unfrozen.`], lock: ['Lock terminal?', `Terminal ${id} stops accepting payments immediately.`], suspend: ['Suspend merchant?', `${cs.entity} and its terminals stop accepting payments.`] }[kind];
    const r = await confirm({ title: labels[0], body: labels[1], reason: 'Reason', danger: true, ok: 'Confirm' });
    if (!r) return;
    update((d) => {
      let msg = '';
      if (kind === 'freeze') { const c = d.customers.find((x) => x.id === id); if (c) { c.thumb = 'Frozen'; msg = `Froze Thumb Pay for ${c.name}`; } else msg = 'No customer linked to this case'; }
      if (kind === 'lock') { const t = d.terminals.find((x) => x.id === id) ?? d.terminals.find((x) => cs.entity.includes(x.merchant) && x.mid); if (t) { t.status = 'Locked'; msg = `Locked terminal ${t.id}`; } else msg = 'No terminal linked to this case'; }
      if (kind === 'suspend') { const m = d.merchants.find((x) => x.id === id) ?? d.merchants.find((x) => cs.entity.includes(x.name)); if (m) { m.status = 'Suspended'; msg = `Suspended ${m.name}`; } else msg = 'No merchant linked to this case'; }
      const c = d.cases.find((x) => x.id === cs.id)!;
      c.notes.unshift({ who: d.admin.user, at: Date.now(), text: `${msg}. ${r.reason}` });
      c.status = 'Pending action';
      audit(d, `${msg} (${cs.id})`, r.reason);
      toast(msg);
    });
  };

  return (
    <>
      <div><h1 className="h1">Fraud and risk</h1><p className="sub">Alerts, investigations, rules and blocklists. Blocked payments create alerts here automatically.</p></div>
      <Tabs tabs={TABS} value={tab} onChange={setTab} />

      {tab === 'Alerts' && (
        <>
          <div className="row wrap sb">
            <Chips options={['All', 'Critical', 'High', 'Medium', 'Low'] as const} value={sev} onChange={setSev} />
            <label className="row" style={{ fontSize: 13 }}><input type="checkbox" checked={showResolved} onChange={(e) => setShowResolved(e.target.checked)} /> Show resolved</label>
          </div>
          {alerts.length === 0 ? <Empty title="No open alerts" sub="Nice and quiet." /> : (
            <div className="tw">
              <table className="tbl">
                <thead><tr><th>Severity</th><th>Alert</th><th>Type</th><th>Entity</th><th>Time</th><th>Owner</th><th>Status</th><th /></tr></thead>
                <tbody>
                  {alerts.map((a) => (
                    <tr key={a.id}>
                      <td><Pill tone={SEV[a.sev]}>{a.sev}</Pill></td>
                      <td className="b" style={{ whiteSpace: 'normal', minWidth: 260 }}>{a.text}<span className="mu" style={{ display: 'block', fontWeight: 600, fontSize: 12 }}>{a.id}</span></td>
                      <td>{a.type}</td><td>{a.entity}</td><td className="mu">{time(a.at)}</td><td>{a.owner}</td><td><Pill>{a.status}</Pill></td>
                      <td>
                        {a.status !== 'Resolved' && (
                          <div className="row" style={{ gap: 6 }}>
                            <button className="btn sm b-pr" onClick={() => {
                              update((d) => { const x = d.alerts.find((y) => y.id === a.id)!; x.status = 'Investigating'; x.owner = d.admin.user; });
                              const id = openCase(a.text, a.entity, a.sev, undefined, `alert ${a.id}`);
                              setCaseSel(id);
                              setTab('Cases');
                            }}>Open case</button>
                            <button className="btn sm b-ou" onClick={async () => {
                              const r = await confirm({ title: `Resolve ${a.id}?`, body: 'Mark this alert as resolved with no further action.', reason: 'Outcome', ok: 'Resolve' });
                              if (r) { update((d) => { d.alerts.find((y) => y.id === a.id)!.status = 'Resolved'; audit(d, `Resolved alert ${a.id}`, r.reason); }); toast(`${a.id} resolved`); }
                            }}>Resolve</button>
                          </div>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </>
      )}

      {tab === 'Cases' && (s.cases.length === 0 ? <Empty title="No cases" /> : (
        <div className="row wrap" style={{ alignItems: 'flex-start', gap: 16 }}>
          <div className="col" style={{ flex: '1 1 260px', maxWidth: 360 }}>
            {s.cases.map((c) => (
              <button key={c.id} className="card" style={{ textAlign: 'left', font: 'inherit', color: 'inherit', cursor: 'pointer', borderColor: c.id === cs.id ? 'var(--pr)' : undefined }} onClick={() => setCaseSel(c.id)}>
                <div className="row sb"><span className="b">{c.id}</span><Pill tone={SEV[c.sev]}>{c.sev}</Pill></div>
                <span style={{ fontSize: 13.5 }}>{c.title}</span>
                <div className="row sb"><span className="mu" style={{ fontSize: 12 }}>{c.owner}</span><Pill>{c.status}</Pill></div>
              </button>
            ))}
          </div>
          <div className="card" style={{ flex: '2 1 460px' }}>
            <div className="row sb wrap">
              <div><div className="mu b" style={{ fontSize: 12 }}>{cs.id} · opened {dateTime(cs.opened)}</div><h3 style={{ fontSize: 18 }}>{cs.title}</h3></div>
              <div className="row"><Pill tone={SEV[cs.sev]}>{cs.sev}</Pill><Pill>{cs.status}</Pill></div>
            </div>
            <div className="row wrap">
              <label className="fld" style={{ flex: '1 1 200px' }}><span className="lb">Assigned to</span><select className="in" value={cs.owner} onChange={(e) => { update((d) => void (d.cases.find((x) => x.id === cs.id)!.owner = e.target.value)); toast(`Assigned to ${e.target.value}`); }}>{['Sana Malik', 'Hira Shah', 'Omar Farooq', 'Bilal Ahmed'].map((o) => <option key={o}>{o}</option>)}</select></label>
              <div className="fld" style={{ flex: '1 1 200px' }}><span className="lb">Entity</span><span style={{ paddingTop: 10 }}>{cs.entity}</span></div>
            </div>
            <div className="grid g-3" style={{ gap: 10 }}>
              <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start' }}><span className="lb">Linked transaction</span>{cs.tx ? <Link className="lnk" href={`/admin/transactions?ref=${cs.tx}`}>{cs.tx}</Link> : '—'}</div>
              <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start' }}><span className="lb">Entity ID</span>{entityId(cs.entity)}</div>
              <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start' }}><span className="lb">Outcome</span>{cs.outcome ?? 'Open'}</div>
            </div>
            {cs.status !== 'Resolved' ? (
              <div className="row wrap">
                <button className="btn b-ou" onClick={() => caseAction('freeze')}><Icon n="freeze" s={16} /> Freeze customer</button>
                <button className="btn b-ou" onClick={() => caseAction('lock')}><Icon n="lock" s={16} /> Lock terminal</button>
                <button className="btn b-ou" onClick={() => caseAction('suspend')}><Icon n="store" s={16} /> Suspend merchant</button>
                <button className="btn b-pr" onClick={async () => {
                  const r = await confirm({ title: `Resolve ${cs.id}`, body: 'Pick the outcome. Linked alerts close automatically.', checks: ['Confirmed fraud', 'False positive', 'Customer error'], reason: 'Summary', ok: 'Resolve case' });
                  if (!r) return;
                  update((d) => {
                    const c = d.cases.find((x) => x.id === cs.id)!;
                    c.status = 'Resolved';
                    c.outcome = r.checks.join(', ');
                    c.notes.unshift({ who: d.admin.user, at: Date.now(), text: `Resolved as ${c.outcome}. ${r.reason}` });
                    d.alerts.forEach((a) => a.entity === cs.entity && (a.status = 'Resolved'));
                    audit(d, `Resolved ${cs.id} as ${c.outcome}`, r.reason);
                  });
                  toast(`${cs.id} resolved`);
                }}>Resolve case</button>
              </div>
            ) : <Pill tone="p-ok">Resolved · {cs.outcome}</Pill>}
            <label className="fld"><span className="lb">Add to timeline</span><textarea className="in" rows={2} value={note} onChange={(e) => setNote(e.target.value)} placeholder="What did you find?" /></label>
            <button className="btn b-se" style={{ alignSelf: 'flex-start' }} disabled={!note.trim()} onClick={() => { update((d) => void d.cases.find((x) => x.id === cs.id)!.notes.unshift({ who: d.admin.user, at: Date.now(), text: note.trim() })); setNote(''); }}>Add note</button>
            {cs.notes.map((n, i) => <div className="tl" key={i}><span className="tld" /><div><div className="b" style={{ fontSize: 13 }}>{n.who} <span className="mu" style={{ fontWeight: 600 }}>· {dateTime(n.at)}</span></div><div style={{ fontSize: 13.5 }}>{n.text}</div></div></div>)}
          </div>
        </div>
      ))}

      {tab === 'Rules engine' && (
        <>
          <div className="tw">
            <table className="tbl">
              <thead><tr><th>Rule</th><th>Name</th><th>Condition</th><th>Action</th><th>Hits</th><th>Active</th></tr></thead>
              <tbody>
                {s.rules.map((r) => (
                  <tr key={r.id}>
                    <td className="b">{r.id}</td><td className="b">{r.name}</td><td className="mu" style={{ whiteSpace: 'normal' }}>{r.cond}</td><td>{r.act}</td><td>{r.hits}</td>
                    <td><button className={r.on ? 'tg on' : 'tg'} role="switch" aria-checked={r.on} aria-label={`Toggle ${r.id}`} onClick={() => { update((d) => { const x = d.rules.find((y) => y.id === r.id)!; x.on = !x.on; audit(d, `${x.on ? 'Enabled' : 'Disabled'} rule ${r.id}`); }); toast(`${r.id} turned ${r.on ? 'off' : 'on'}`); }}><span /></button></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <div className="card">
            <h3>Rule builder</h3>
            {(['1', '2'] as const).map((n) => (
              <div className="row wrap" key={n}>
                <span className="pill p-pr">{n === '1' ? 'IF' : 'AND'}</span>
                <select className="in" style={{ width: 180 }} value={rb[`f${n}`]} onChange={(e) => { setRb({ ...rb, [`f${n}`]: e.target.value }); setTest(null); }}>{FIELDS.map((o) => <option key={o}>{o}</option>)}</select>
                <select className="in" style={{ width: 90 }} value={rb[`o${n}`]} onChange={(e) => { setRb({ ...rb, [`o${n}`]: e.target.value }); setTest(null); }}>{OPS.map((o) => <option key={o}>{o}</option>)}</select>
                <input className="in" style={{ width: 140 }} value={rb[`v${n}`]} onChange={(e) => { setRb({ ...rb, [`v${n}`]: e.target.value }); setTest(null); }} aria-label="Value" />
              </div>
            ))}
            <div className="row wrap"><span className="pill p-wa">THEN</span><select className="in" style={{ width: 220 }} value={rb.act} onChange={(e) => setRb({ ...rb, act: e.target.value })}>{ACTS.map((o) => <option key={o}>{o}</option>)}</select><input className="in" style={{ width: 220 }} placeholder="Rule name" value={rb.name} onChange={(e) => setRb({ ...rb, name: e.target.value })} /></div>
            <div className="row wrap">
              <button className="btn b-ou" onClick={() => {
                const v = parseFloat(rb.v1.replace(/,/g, '')) || 0;
                const match = (t: State['txns'][number]) => {
                  const a = rb.f1 === 'Amount' ? (rb.o1 === '>' ? t.amt > v : rb.o1 === '<' ? t.amt < v : t.amt === v) : true;
                  const b = rb.f2 === 'Customer city' ? (rb.o2 === 'is not' ? t.city !== rb.v2 : t.city === rb.v2) : rb.f2 === 'Method' ? (rb.o2 === 'is not' ? t.method !== rb.v2 : t.method === rb.v2) : true;
                  return a && b;
                };
                const week = s.txns.filter((t) => t.at > Date.now() - 7 * 86400000);
                const hits = week.filter(match);
                setTest(`Would have matched ${hits.length} of ${week.length} stored transactions in the last 7 days across ${new Set(hits.map((h) => h.mid)).size} merchants.`);
              }}><Icon n="play" s={14} /> Test on last 7 days</button>
              <button className="btn b-pr" onClick={() => {
                update((d) => {
                  const id = `R-${13 + d.rules.length - 6}`;
                  d.rules.push({ id, name: rb.name || `Custom: ${rb.f1} ${rb.o1} ${rb.v1}`, cond: `IF ${rb.f1} ${rb.o1} ${rb.v1} AND ${rb.f2} ${rb.o2} ${rb.v2}`, act: rb.act, on: true, hits: 0 });
                  audit(d, `Created rule ${id}`);
                });
                setTest(null);
                toast('Rule saved and active');
              }}>Save rule</button>
            </div>
            {test && <div className="chk" style={{ background: 'var(--ins)', color: 'var(--in)' }}><Icon n="chart" />{test}</div>}
          </div>
        </>
      )}

      {tab === 'Blocklist' && (
        <>
          <Chips options={['Devices', 'CNICs', 'IBANs'] as const} value={bl} onChange={setBl} />
          <div className="row" style={{ maxWidth: 560 }}>
            <input className="in" placeholder={bl === 'Devices' ? 'IMEI or terminal serial' : bl === 'CNICs' ? '12345-•••••••-1 (reason)' : 'PK.. (reason)'} value={blNew} onChange={(e) => setBlNew(e.target.value)} aria-label="New blocklist entry" />
            <button className="btn b-pr" disabled={!blNew.trim()} onClick={() => { update((d) => { d.blocklist[bl].unshift(blNew.trim()); audit(d, `Added ${blNew.trim()} to ${bl} blocklist`); }); setBlNew(''); toast(`Added to ${bl} blocklist`); }}>Add</button>
          </div>
          <div className="card" style={{ gap: 0, padding: '4px 16px' }}>
            {s.blocklist[bl].length === 0 && <p className="sub" style={{ padding: 12 }}>Empty.</p>}
            {s.blocklist[bl].map((x, i) => (
              <div className="kv" key={x + i} style={{ alignItems: 'center' }}>
                <span style={{ color: 'var(--tx)', fontWeight: 700 }}>{x}</span>
                <span><button className="btn sm b-ou" onClick={() => { update((d) => { d.blocklist[bl].splice(i, 1); audit(d, `Removed ${x} from blocklist`); }); toast('Removed from blocklist'); }}>Remove</button></span>
              </div>
            ))}
          </div>
        </>
      )}
    </>
  );
}
