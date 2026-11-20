'use client';

import { Pill, useUI } from '@/components/ui';
import { rs } from '@/lib/format';
import { audit, update, useStore } from '@/lib/store';

export default function Settlements() {
  const s = useStore();
  const { confirm, toast } = useUI();
  const start = new Date();
  start.setHours(0, 0, 0, 0);
  const todayNet = s.txns.filter((t) => t.at >= start.getTime() && t.status === 'Success').reduce((a, t) => a + t.amt, 0);
  const matched = 3046 + (5 - s.unmatched.length);
  return (
    <>
      <div className="row sb wrap">
        <div><h1 className="h1">Settlements and reconciliation</h1><p className="sub">Merchant payouts go out nightly at 11:00 PM via Raast. Today&apos;s recorded payments add {rs(todayNet)} to batch STL-1811.</p></div>
        <button className="btn b-pr" disabled={s.settlements[0].st !== 'Pending'} onClick={async () => {
          if (!(await confirm({ title: 'Run tonight’s settlement now?', body: `Sends batch ${s.settlements[0].id} (${rs(s.settlements[0].amt + todayNet)}) to ${s.settlements[0].merchants.toLocaleString('en-US')} merchants via Raast.`, ok: 'Run settlement' }))) return;
          update((d) => { d.settlements[0].st = 'Processing'; d.settlements[0].amt += todayNet; audit(d, `Started settlement ${d.settlements[0].id}`); });
          toast('Settlement processing');
          setTimeout(() => { update((d) => void (d.settlements[0].st = 'Paid')); toast('Settlement paid'); }, 2500);
        }}>Run settlement now</button>
      </div>
      <div className="tw">
        <table className="tbl">
          <thead><tr><th>Batch</th><th>Date</th><th className="r">Merchants</th><th className="r">Amount</th><th>Status</th><th /></tr></thead>
          <tbody>
            {s.settlements.map((b, i) => (
              <tr key={b.id}>
                <td className="b">{b.id}</td><td>{b.date}</td><td className="r">{b.merchants.toLocaleString('en-US')}</td><td className="r b">{rs(b.amt + (i === 0 && b.st === 'Pending' ? todayNet : 0))}</td><td><Pill>{b.st}</Pill></td>
                <td>{b.st === 'Failed' && <button className="btn sm b-ou" onClick={() => { update((d) => { d.settlements[i].st = 'Paid'; audit(d, `Retried settlement ${b.id}`); }); toast(`${b.id} retried and paid`); }}>Retry batch</button>}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <div className="grid g-2">
        <div className="card">
          <h3>Failed payouts</h3>
          <div style={{ overflowX: 'auto' }}>
            <table className="tbl">
              <thead><tr><th>Payout</th><th>Merchant</th><th className="r">Amount</th><th>Reason</th><th>Status</th><th /></tr></thead>
              <tbody>
                {s.payouts.map((p, i) => (
                  <tr key={p.id}>
                    <td className="b">{p.id}</td><td>{p.merchant}</td><td className="r b">{rs(p.amt)}</td><td className="mu">{p.why}</td><td><Pill>{p.st}</Pill></td>
                    <td>{p.st === 'Failed' && <button className="btn sm b-pr" onClick={() => { update((d) => { d.payouts[i].st = 'Paid'; audit(d, `Retried payout ${p.id}`); }); toast(`${p.id} retried and paid via Raast`); }}>Retry</button>}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
        <div className="card">
          <h3>Reconciliation · yesterday</h3>
          <div className="grid" style={{ gridTemplateColumns: 'repeat(2,minmax(0,1fr))', gap: 10 }}>
            <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start' }}><span className="lb">BPay ledger</span><span className="num b">Rs 4,602,180 · 3,051 entries</span></div>
            <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start' }}><span className="lb">Partner Bank statement</span><span className="num b">Rs 4,598,940 · 3,048 entries</span></div>
            <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start', background: 'var(--oks)', color: 'var(--ok)' }}><span className="lb">Matched</span><span className="num b" style={{ fontSize: 20 }}>{matched.toLocaleString('en-US')}</span></div>
            <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start', background: s.unmatched.length ? 'var(--ers)' : 'var(--oks)', color: s.unmatched.length ? 'var(--er)' : 'var(--ok)' }}><span className="lb">Unmatched</span><span className="num b" style={{ fontSize: 20 }}>{s.unmatched.length}</span></div>
          </div>
          {s.unmatched.length === 0 ? <Pill tone="p-ok">Fully reconciled</Pill> : (
            <div style={{ overflowX: 'auto' }}>
              <table className="tbl">
                <thead><tr><th>Reference</th><th>Found in</th><th className="r">Amount</th><th>Note</th><th /></tr></thead>
                <tbody>
                  {s.unmatched.map((u) => (
                    <tr key={u.id}>
                      <td className="b">{u.ref}</td><td>{u.src}</td><td className="r">{rs(u.amt)}</td><td className="mu">{u.note}</td>
                      <td><button className="btn sm b-ou" onClick={async () => { const r = await confirm({ title: `Resolve ${u.ref}`, checks: ['Matched manually', 'Adjustment posted', 'Written off'], reason: 'Note', ok: 'Resolve' }); if (r) { update((d) => { d.unmatched = d.unmatched.filter((x) => x.id !== u.id); audit(d, `Resolved reconciliation item ${u.ref}: ${r.checks.join(', ')}`, r.reason); }); toast(`${u.ref} resolved`); } }}>Resolve</button></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </div>
    </>
  );
}
