'use client';

import { useRouter } from 'next/navigation';
import { useEffect, useState } from 'react';
import Icon from '@/components/Icon';
import { CITY_XY, Pill, PK_OUTLINE, Tabs, useUI } from '@/components/ui';
import { advanceDispatch, assignTerminal, generateActivationCode, update, useStore } from '@/lib/store';

const TABS = ['List', 'Map', 'Inventory & dispatch'] as const;
const COLORS: Record<string, string> = { Online: '#17804A', Offline: '#7C8A85', Locked: '#C0362C', 'In warehouse': '#2459C9', 'In transit': '#B7791F' };

export default function Terminals() {
  const s = useStore();
  const router = useRouter();
  const { confirm, toast } = useUI();
  const [tab, setTab] = useState<(typeof TABS)[number]>('List');
  const [pop, setPop] = useState<string | null>(null);
  const [mid, setMid] = useState('');
  const [tid, setTid] = useState('');
  const [newSerial, setNewSerial] = useState('');

  useEffect(() => {
    const p = new URLSearchParams(window.location.search);
    if (p.get('tab') === 'dispatch') setTab('Inventory & dispatch');
    if (p.get('mid')) setMid(p.get('mid')!);
  }, []);

  const stock = s.terminals.filter((t) => t.status === 'In warehouse');
  const eligible = s.merchants.filter((m) => m.status === 'Approved — awaiting device' || m.status === 'Active');
  const selMid = mid || eligible[0]?.id || '';
  const selTid = tid && stock.some((t) => t.id === tid) ? tid : stock[0]?.id ?? '';
  const dispatches = s.terminals.filter((t) => t.dispatch);
  const pt = s.terminals.find((t) => t.id === pop);

  return (
    <>
      <div><h1 className="h1">Terminals</h1><p className="sub">Device fleet, health and dispatch</p></div>
      <Tabs tabs={TABS} value={tab} onChange={setTab} />

      {tab === 'List' && (
        <div className="tw">
          <table className="tbl">
            <thead><tr><th>Terminal</th><th>Serial</th><th>Model</th><th>Merchant</th><th>Status</th><th>Battery</th><th>Signal</th><th>App</th><th>Sensor</th><th>Paper</th><th>Last seen</th></tr></thead>
            <tbody>
              {s.terminals.map((t) => (
                <tr key={t.id} className="ck" onClick={() => router.push(`/admin/terminals/view?id=${t.id}`)}>
                  <td className="b">{t.id}</td><td className="mu">{t.serial}</td><td>{t.model}</td><td>{t.merchant}</td><td><Pill>{t.status}</Pill></td>
                  <td className={t.bat < 20 ? 'b dn' : ''}>{t.bat}%</td><td>{t.sig}/4</td><td>{t.ver}</td><td><Pill tone={t.sensor === 'OK' ? 'p-ok' : 'p-wa'}>{t.sensor}</Pill></td><td><Pill tone={t.paper === 'OK' ? 'p-ok' : 'p-wa'}>{t.paper}</Pill></td><td className="mu">{t.seen}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {tab === 'Map' && (
        <div className="row wrap" style={{ alignItems: 'flex-start', gap: 16 }}>
          <div className="card" style={{ flex: '2 1 460px' }}>
            <svg viewBox="0 0 360 300" style={{ width: '100%', height: 'auto', maxHeight: 560 }} role="img" aria-label="Terminal map">
              <polygon points={PK_OUTLINE} style={{ fill: 'var(--sf2)', stroke: 'var(--ln)', strokeWidth: 2 }} />
              {s.terminals.map((t, i) => {
                const c = CITY_XY[t.city] ?? [200, 150];
                return <circle key={t.id} cx={c[0] + ((i * 7) % 17) - 8} cy={c[1] + ((i * 11) % 15) - 7} r={pop === t.id ? 9 : 6} style={{ fill: COLORS[t.status], stroke: '#fff', strokeWidth: 2, cursor: 'pointer' }} onClick={() => setPop(t.id)}><title>{t.id}</title></circle>;
              })}
            </svg>
            <div className="row wrap" style={{ gap: 14 }}>
              {Object.entries(COLORS).map(([k, c]) => <span key={k} className="row" style={{ gap: 6, fontSize: 12.5, fontWeight: 700 }}><span className="dot" style={{ color: c }} />{k} <span className="mu">{s.terminals.filter((t) => t.status === k).length}</span></span>)}
            </div>
          </div>
          <div className="card" style={{ flex: '1 1 260px' }}>
            {pt ? (
              <>
                <div className="row sb"><h3>{pt.id}</h3><Pill>{pt.status}</Pill></div>
                <div><div className="kv"><span>Merchant</span><span>{pt.merchant}</span></div><div className="kv"><span>City</span><span>{pt.city}</span></div><div className="kv"><span>Battery</span><span>{pt.bat}%</span></div><div className="kv"><span>Last seen</span><span>{pt.seen}</span></div></div>
                <button className="btn b-pr" onClick={() => router.push(`/admin/terminals/view?id=${pt.id}`)}>Open terminal</button>
              </>
            ) : (
              <><h3>Select a pin</h3><p className="sub">Click any terminal on the map to see its status.</p></>
            )}
          </div>
        </div>
      )}

      {tab === 'Inventory & dispatch' && (
        <>
          <div className="grid g-3">
            {['Karachi', 'Lahore', 'Islamabad'].map((c) => (
              <div className="card kpi" key={c} style={{ gap: 4 }}>
                <span className="l">{c} warehouse</span>
                <span className="v">{stock.filter((t) => t.city === c).length} units</span>
                <span className="mu" style={{ fontSize: 12 }}>BPay P2 Pro · P2</span>
              </div>
            ))}
          </div>
          <div className="grid g-2">
            <div className="card">
              <h3>Assign a device</h3>
              <label className="fld"><span className="lb">Approved merchant</span><select className="in" value={selMid} onChange={(e) => setMid(e.target.value)}>{eligible.map((m) => <option key={m.id} value={m.id}>{m.name} ({m.id}){m.status !== 'Active' ? ' · awaiting device' : ''}</option>)}</select></label>
              <label className="fld"><span className="lb">Device from warehouse</span><select className="in" value={selTid} onChange={(e) => setTid(e.target.value)}>{stock.map((t) => <option key={t.id} value={t.id}>{t.id} · {t.model} · {t.serial} · {t.city}</option>)}</select></label>
              {stock.length === 0 && <span className="err">No devices in stock. Receive new stock below.</span>}
              <button className="btn b-pr" style={{ alignSelf: 'flex-start' }} disabled={!selMid || !selTid} onClick={async () => {
                const m = s.merchants.find((x) => x.id === selMid)!;
                if (!(await confirm({ title: `Assign ${selTid} to ${m.name}?`, body: `The device is packed for courier dispatch to ${m.area}, ${m.city}.`, ok: 'Assign and pack' }))) return;
                assignTerminal(selTid, selMid);
                toast(`${selTid} assigned to ${m.name}`);
              }}>Assign and pack</button>
              <hr style={{ border: 0, borderTop: '1px solid var(--ln)', width: '100%' }} />
              <h3>Receive new stock</h3>
              <div className="row">
                <input className="in" placeholder="Serial, e.g. BPX-25-014420" value={newSerial} onChange={(e) => setNewSerial(e.target.value)} />
                <button className="btn b-ou" disabled={newSerial.trim().length < 6} onClick={() => {
                  update((d) => {
                    const id = `T-0${410 + d.terminals.length}`;
                    d.terminals.push({ id, serial: newSerial.trim().toUpperCase(), model: 'BPay P2 Pro', merchant: '—', mid: '', status: 'In warehouse', bat: 100, sig: 0, ver: '3.2.1', sensor: 'OK', paper: 'OK', seen: 'Karachi warehouse', city: 'Karachi', location: [{ at: Date.now(), text: 'Received at Karachi warehouse' }] });
                  });
                  setNewSerial('');
                  toast('Device added to Karachi warehouse');
                }}>Add</button>
              </div>
            </div>
            <div className="card">
              <h3>Courier tracking</h3>
              {dispatches.length === 0 && <p className="sub">Assign a device to start tracking Packed → Shipped → Delivered → Activated.</p>}
              {dispatches.map((t) => {
                const d = t.dispatch!;
                return (
                  <div key={t.id} className="col" style={{ border: '1px solid var(--ln)', borderRadius: 14, padding: 12 }}>
                    <div className="row sb wrap"><b>{t.id} → {t.merchant}</b><span className="mu num" style={{ fontSize: 12 }}>{d.courier}</span></div>
                    <div className="row wrap" style={{ gap: 6 }}>{['Packed', 'Shipped', 'Delivered', 'Activated'].map((x, i) => <Pill key={x} tone={i <= d.stage ? 'p-ok' : 'p-mu'}>{x}</Pill>)}</div>
                    <div className="row sb wrap" style={{ background: 'var(--sf2)', borderRadius: 12, padding: 10 }}>
                      <span><span className="lb" style={{ display: 'block' }}>Activation code</span>{d.code ? <span className="num b" style={{ fontSize: 20, letterSpacing: '.1em' }}>{d.code}</span> : <span className="mu">Not generated</span>}</span>
                      {d.stage < 3 && <button className="btn sm b-ou" onClick={() => { generateActivationCode(t.id); toast('Activation code sent to the merchant by SMS'); }}><Icon n="key" s={14} /> {d.code ? 'Regenerate' : 'Generate code'}</button>}
                    </div>
                    {d.stage < 3 ? (
                      <button className="btn sm b-pr" style={{ alignSelf: 'flex-start' }} onClick={() => {
                        if (d.stage === 2 && !d.code) return toast('Generate an activation code before activation');
                        advanceDispatch(t.id);
                        toast(d.stage === 2 ? `${t.id} activated and online` : `Marked as ${['Shipped', 'Delivered', 'Activated'][d.stage]}`);
                      }}>Mark as {['Shipped', 'Delivered', 'Activated'][d.stage]}</button>
                    ) : <Pill tone="p-ok">Terminal online · merchant active</Pill>}
                    <span className="hint">The merchant can also activate by typing the code on their BPay for Business status page.</span>
                  </div>
                );
              })}
            </div>
          </div>
        </>
      )}
    </>
  );
}
