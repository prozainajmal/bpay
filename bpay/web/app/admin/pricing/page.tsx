'use client';

import { useState } from 'react';
import Icon from '@/components/Icon';
import { Bars, KV, Pill, useUI } from '@/components/ui';
import { parseAmount, rs } from '@/lib/format';
import { audit, update, useStore } from '@/lib/store';
import type { Plan } from '@/lib/types';

export default function Pricing() {
  const s = useStore();
  const { toast } = useUI();
  const [edit, setEdit] = useState<(Omit<Plan, 'mdr' | 'qr' | 'rent'> & { mdr: string; qr: string; rent: string }) | null>(null);
  const [comm, setComm] = useState({ w: String(s.agentCommission.withdrawal), d: String(s.agentCommission.deposit) });
  const [paid, setPaid] = useState<string[]>([]);

  // Revenue model from stored data: MDR on successful payments by plan, rent per terminal, minus NADRA and agent costs.
  const ok = s.txns.filter((t) => t.status === 'Success');
  const planOf = (mid: string) => s.plans.find((p) => p.name === s.merchants.find((m) => m.id === mid)?.plan) ?? s.plans[0];
  const mdr = 3_870_000 + ok.reduce((a, t) => a + (t.amt * (t.method === 'QR' ? planOf(t.mid).qr : planOf(t.mid).mdr)) / 100, 0);
  const rent = 1_660_000 + s.terminals.filter((t) => t.status === 'Online').reduce((a, t) => a + planOf(t.mid).rent, 0);
  const nadra = 1_690_000 + s.txns.length * 3;
  const agents = 412_000 + ok.filter((t) => t.method === 'Cash withdrawal').length * s.agentCommission.withdrawal + ok.filter((t) => t.method === 'Cash deposit').length * s.agentCommission.deposit;
  const net = mdr + rent - nadra - agents;

  const byCity: Record<string, number> = {};
  ok.forEach((t) => (byCity[t.city] = (byCity[t.city] ?? 0) + (t.amt * planOf(t.mid).mdr) / 100));
  const cashMerchants = Array.from(new Set(ok.filter((t) => t.method.startsWith('Cash')).map((t) => t.mid)));

  return (
    <>
      <div className="row sb wrap">
        <div><h1 className="h1">Commission and pricing</h1><p className="sub">Plan changes show up on the BPay for Business pricing page.</p></div>
        <button className="btn b-pr" onClick={() => setEdit({ id: 'new', name: '', mdr: '0.9', qr: '0.5', rent: '1,200' })}><Icon n="plus" s={16} /> New plan</button>
      </div>
      <div className="grid g-3">
        {s.plans.map((p) => (
          <div className="card" key={p.id}>
            <div className="row sb"><h3 style={{ fontSize: 17 }}>{p.name}</h3><Pill tone="p-pr">{s.merchants.filter((m) => m.plan === p.name).length} merchants</Pill></div>
            <div><KV k="Thumb Pay MDR" v={`${p.mdr}%`} /><KV k="QR MDR" v={`${p.qr}%`} /><KV k="Terminal rent" v={`${rs(p.rent)} / month`} /></div>
            <button className="btn b-ou" onClick={() => setEdit({ ...p, mdr: String(p.mdr), qr: String(p.qr), rent: String(p.rent) })}>Edit plan</button>
          </div>
        ))}
        <div className="card">
          <h3 style={{ fontSize: 17 }}>Agent commission</h3>
          <label className="fld"><span className="lb">Cash withdrawal (Rs per transaction)</span><input className="in num" value={comm.w} onChange={(e) => setComm({ ...comm, w: e.target.value })} /></label>
          <label className="fld"><span className="lb">Cash deposit (Rs per transaction)</span><input className="in num" value={comm.d} onChange={(e) => setComm({ ...comm, d: e.target.value })} /></label>
          <button className="btn b-ou" onClick={() => { update((d) => { d.agentCommission = { withdrawal: parseAmount(comm.w), deposit: parseAmount(comm.d) }; audit(d, `Agent commission set to Rs ${comm.w} / Rs ${comm.d}`); }); toast('Agent commission saved'); }}>Save</button>
        </div>
      </div>
      {edit && (
        <div className="card" style={{ border: '2px solid var(--pr)' }}>
          <h3>{edit.id === 'new' ? 'New plan' : `Edit ${edit.name}`}</h3>
          <div className="row wrap" style={{ alignItems: 'flex-end' }}>
            <label className="fld" style={{ flex: '2 1 200px' }}><span className="lb">Plan name</span><input className="in" value={edit.name} onChange={(e) => setEdit({ ...edit, name: e.target.value })} /></label>
            <label className="fld" style={{ flex: '1 1 120px' }}><span className="lb">Thumb Pay MDR %</span><input className="in num" value={edit.mdr} onChange={(e) => setEdit({ ...edit, mdr: e.target.value })} /></label>
            <label className="fld" style={{ flex: '1 1 120px' }}><span className="lb">QR MDR %</span><input className="in num" value={edit.qr} onChange={(e) => setEdit({ ...edit, qr: e.target.value })} /></label>
            <label className="fld" style={{ flex: '1 1 140px' }}><span className="lb">Rent Rs / month</span><input className="in num" value={edit.rent} onChange={(e) => setEdit({ ...edit, rent: e.target.value })} /></label>
          </div>
          <div className="row">
            <button className="btn b-pr" onClick={() => {
              const m = parseFloat(edit.mdr), q = parseFloat(edit.qr);
              if (!edit.name.trim() || isNaN(m) || isNaN(q) || m > 5) return toast('Enter a name and MDR values between 0 and 5%');
              update((d) => {
                const p: Plan = { id: edit.id === 'new' ? `p${Date.now()}` : edit.id, name: edit.name.trim(), mdr: m, qr: q, rent: parseAmount(edit.rent) };
                const old = d.plans.find((x) => x.id === edit.id);
                if (old) { d.merchants.forEach((mm) => mm.plan === old.name && (mm.plan = p.name)); Object.assign(old, p); } else d.plans.push(p);
                audit(d, `Saved pricing plan ${p.name}`, `MDR ${p.mdr}%, QR ${p.qr}%, rent Rs ${p.rent}`);
              });
              setEdit(null);
              toast('Plan saved');
            }}>Save plan</button>
            <button className="btn b-se" onClick={() => setEdit(null)}>Cancel</button>
          </div>
        </div>
      )}
      <div className="grid g-2">
        <div className="card">
          <div className="row sb"><h3>Revenue · month to date</h3><Pill tone="p-ok">{Math.round((net / (mdr + rent)) * 100)}% net margin</Pill></div>
          <div>
            <KV k="MDR revenue" v={rs(mdr)} />
            <KV k="Terminal rent" v={rs(rent)} />
            <KV k={`NADRA verification cost (Rs 3 × checks)`} v={<span className="dn">− {rs(nadra)}</span>} />
            <KV k="Agent commissions" v={<span className="dn">− {rs(agents)}</span>} />
            <KV k={<b style={{ color: 'var(--tx)' }}>Net margin</b>} v={rs(net)} />
          </div>
          <Bars height={120} values={[0.41, 0.52, 0.61, 0.7, 0.84].map((x) => x * net).concat([net])} labels={['6 months ago', 'This month']} />
        </div>
        <div className="card">
          <h3>MDR earned from stored payments, by city</h3>
          <div style={{ overflowX: 'auto' }}><table className="tbl"><thead><tr><th>City</th><th className="r">MDR</th></tr></thead><tbody>{Object.entries(byCity).sort((a, b) => b[1] - a[1]).map(([c, v]) => <tr key={c}><td className="b">{c}</td><td className="r">{rs(v)}</td></tr>)}</tbody></table></div>
          <h3>By plan</h3>
          <div style={{ overflowX: 'auto' }}><table className="tbl"><thead><tr><th>Plan</th><th className="r">Merchants</th><th className="r">Volume</th></tr></thead><tbody>{s.plans.map((p) => <tr key={p.id}><td className="b">{p.name}</td><td className="r">{s.merchants.filter((m) => m.plan === p.name).length}</td><td className="r">{rs(s.merchants.filter((m) => m.plan === p.name).reduce((a, m) => a + m.vol, 0))}</td></tr>)}</tbody></table></div>
        </div>
      </div>
      <div className="card">
        <h3>Merchant commission payouts (agent services)</h3>
        {cashMerchants.length === 0 ? <p className="sub">No cash withdrawals or deposits recorded yet.</p> : (
          <div style={{ overflowX: 'auto' }}><table className="tbl"><thead><tr><th>Merchant</th><th>Activity</th><th className="r">Commission</th><th>Status</th><th /></tr></thead><tbody>
            {cashMerchants.map((mid) => {
              const w = ok.filter((t) => t.mid === mid && t.method === 'Cash withdrawal').length;
              const d = ok.filter((t) => t.mid === mid && t.method === 'Cash deposit').length;
              const amt = w * s.agentCommission.withdrawal + d * s.agentCommission.deposit;
              const isPaid = paid.includes(mid);
              return (
                <tr key={mid}><td className="b">{s.merchants.find((m) => m.id === mid)?.name}</td><td className="mu">{w} withdrawals · {d} deposits</td><td className="r b">{rs(amt)}</td><td><Pill>{isPaid ? 'Paid' : 'Pending'}</Pill></td>
                  <td>{!isPaid && <button className="btn sm b-pr" onClick={() => { setPaid([...paid, mid]); update((x) => audit(x, `Paid agent commission ${rs(amt)} to ${mid}`)); toast('Commission paid'); }}>Pay now</button>}</td></tr>
              );
            })}
          </tbody></table></div>
        )}
      </div>
    </>
  );
}
