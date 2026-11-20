'use client';

import Link from 'next/link';
import { useSearchParams, useRouter } from 'next/navigation';
import { Suspense, useState } from 'react';
import Icon from '@/components/Icon';
import { Empty, KV, Pill, useUI } from '@/components/ui';
import { dateTime, maskCnic, maskPhone, parseAmount, rs } from '@/lib/format';
import { audit, findCustomer, patchCustomer, update, usedToday, useStore } from '@/lib/store';

export default function Page() {
  return (
    <Suspense>
      <CustomerDetail />
    </Suspense>
  );
}

function CustomerDetail() {
  const id = useSearchParams().get('id') ?? '';
  const s = useStore();
  const router = useRouter();
  const { confirm, toast } = useUI();
  const [revealed, setRevealed] = useState(false);
  const c = findCustomer(s, decodeURIComponent(id));
  if (!c) return <Empty title="Customer not found"><Link href="/admin/customers" className="lnk">Back</Link></Empty>;
  const used = usedToday(s, c.id);
  const txns = s.txns.filter((t) => t.custId === c.id);
  const ini = c.name.split(' ').map((w) => w[0]).join('').slice(0, 2);

  return (
    <>
      <Link href="/admin/customers" className="lnk"><Icon n="left" s={16} /> Customers</Link>
      <div className="row sb wrap">
        <div className="row">
          <span className="av" style={{ width: 52, height: 52, borderRadius: 99, fontSize: 16 }}>{ini}</span>
          <div>
            <h1 className="h1">{c.name}</h1>
            <div className="row wrap" style={{ gap: 8, marginTop: 4 }}>
              <Pill tone={c.thumb === 'Active' ? 'p-ok' : c.thumb === 'Frozen' ? 'p-er' : 'p-mu'}>Thumb Pay {c.thumb}</Pill>
              <Pill tone="p-pr">{c.kyc}</Pill>
              {c.blocked && <Pill tone="p-er">Account blocked</Pill>}
              <span className="mu" style={{ fontSize: 13 }}>{c.id} · {c.city} · since {c.joined}</span>
            </div>
          </div>
        </div>
        <div className="row wrap">
          {c.thumb === 'Active' && <button className="btn b-de" onClick={async () => { const r = await confirm({ title: `Freeze Thumb Pay for ${c.name}?`, body: 'No shop can charge this customer by thumb until unfrozen. The customer is notified by SMS and in the app.', reason: 'Reason', danger: true, ok: 'Freeze' }); if (r) { patchCustomer(c.id, { thumb: 'Frozen' }, `Froze Thumb Pay for ${c.id}`, r.reason); toast(`Thumb Pay frozen for ${c.name}`); } }}><Icon n="freeze" s={16} /> Freeze Thumb Pay</button>}
          {c.thumb === 'Frozen' && <button className="btn b-pr" onClick={async () => { const r = await confirm({ title: 'Unfreeze Thumb Pay?', body: 'Payments by thumb resume immediately.', reason: 'Reason', ok: 'Unfreeze' }); if (r) { patchCustomer(c.id, { thumb: 'Active' }, `Unfroze Thumb Pay for ${c.id}`, r.reason); toast('Thumb Pay unfrozen'); } }}>Unfreeze</button>}
          <button className="btn b-ou" onClick={async () => { if (await confirm({ title: 'Reset BPay PIN?', body: 'The current PIN stops working. The customer sets a new one with an OTP in the app.', ok: 'Reset PIN' })) { update((d) => audit(d, `Reset BPay PIN for ${c.id}`)); toast(`PIN reset link sent to ${c.name}`); } }}>Reset BPay PIN</button>
          {c.blocked ? (
            <button className="btn b-ou" onClick={async () => { const r = await confirm({ title: 'Unblock account?', reason: 'Reason', ok: 'Unblock' }); if (r) { patchCustomer(c.id, { blocked: false }, `Unblocked ${c.id}`, r.reason); toast('Account unblocked'); } }}>Unblock</button>
          ) : (
            <button className="btn b-ou" style={{ color: 'var(--er)' }} onClick={async () => { const r = await confirm({ title: 'Block account?', body: 'The wallet is blocked for all payments and logins. Funds are held until review.', reason: 'Reason', danger: true, ok: 'Block account' }); if (r) { patchCustomer(c.id, { blocked: true, thumb: c.thumb === 'Active' ? 'Frozen' : c.thumb }, `Blocked account ${c.id}`, r.reason); toast(`${c.name} blocked`); } }}>Block account</button>
          )}
          <button className="btn b-ou" onClick={async () => { const r = await confirm({ title: 'Add note', body: 'Notes are visible to BPay staff only.', reason: 'Note', ok: 'Save note' }); if (r) { update((d) => { findCustomer(d, c.id)!.notes.unshift({ who: d.admin.user, at: Date.now(), text: r.reason }); }); toast('Note saved'); } }}>Add note</button>
        </div>
      </div>
      <div className="grid g-3">
        <div className="card">
          <div className="row sb"><h3>Identity</h3>{revealed ? <Pill tone="p-wa">Revealed · logged</Pill> : <button className="btn sm b-ou" onClick={async () => { const r = await confirm({ title: 'Reveal full identity data?', body: `Full CNIC and phone number will be shown for ${c.name}. Your name, the reason and the time are written to the audit log.`, reason: 'Reason for access', ok: 'Reveal' }); if (r) { update((d) => audit(d, `Revealed PII for customer ${c.id}`, r.reason)); setRevealed(true); toast('Revealed. Access logged.'); } }}><Icon n="eye" s={14} /> Reveal</button>}</div>
          <div><KV k="CNIC" v={revealed ? c.cnic : maskCnic(c.cnic)} /><KV k="Phone" v={revealed ? c.phone : maskPhone(c.phone)} /><KV k="KYC level" v={c.kyc} /><KV k="Devices" v={c.devices} /></div>
        </div>
        <div className="card">
          <h3>Thumb Pay</h3>
          <div><KV k="Status" v={c.thumb} /><KV k="Registered fingers" v={`${c.fingers} of 10`} /><KV k="Daily limit" v={rs(c.limit)} /><KV k="Used today" v={rs(used)} /></div>
          <div className="hb"><div style={{ width: `${c.limit ? Math.min(100, (used / c.limit) * 100) : 0}%` }} /></div>
          <button className="btn sm b-ou" style={{ alignSelf: 'flex-start' }} onClick={async () => { const r = await confirm({ title: 'Change daily limit', field: { label: 'Daily limit (Rs, max 25,000)', value: String(c.limit) }, reason: 'Reason', ok: 'Save' }); if (r) { patchCustomer(c.id, { limit: Math.min(s.limits.cap, parseAmount(r.field)) }, `Changed limit for ${c.id}`, r.reason); toast('Limit updated'); } }}>Change limit</button>
        </div>
        <div className="card">
          <h3>Balances and banks</h3>
          <div><KV k="Main wallet" v={rs(c.bal)} /><KV k="Savings Pot" v={rs(c.pot)} /></div>
          <div style={{ fontSize: 13 }}><span className="lb" style={{ display: 'block', marginBottom: 4 }}>Linked banks</span>{c.banks}</div>
          <button className="btn sm b-ou" style={{ alignSelf: 'flex-start' }} onClick={async () => { const r = await confirm({ title: 'Manual wallet credit', body: 'Use only for approved adjustments. Written to the audit log.', field: { label: 'Amount (Rs)', value: '5000' }, reason: 'Reason', ok: 'Credit' }); if (r) { patchCustomer(c.id, { bal: c.bal + parseAmount(r.field) }, `Manual credit for ${c.id}: Rs ${parseAmount(r.field)}`, r.reason); toast('Wallet credited'); } }}>Manual credit</button>
        </div>
      </div>
      {c.notes.length > 0 && (
        <div className="card"><h3>Notes</h3>{c.notes.map((n, i) => <div className="tl" key={i}><span className="tld" /><div><b style={{ fontSize: 13 }}>{n.who}</b> <span className="mu" style={{ fontSize: 12 }}>{dateTime(n.at)}</span><div style={{ fontSize: 13.5 }}>{n.text}</div></div></div>)}</div>
      )}
      <div className="card">
        <div className="row sb"><h3>Transactions</h3><Link className="lnk" href={`/admin/transactions?new=1&cust=${c.id}`}>Record payment for {c.name.split(' ')[0]}</Link></div>
        {txns.length === 0 ? <p className="sub">No transactions yet.</p> : (
          <div style={{ overflowX: 'auto' }}><table className="tbl"><thead><tr><th>Time</th><th>Reference</th><th>Merchant</th><th>Method</th><th className="r">Amount</th><th>Status</th></tr></thead><tbody>
            {txns.map((t) => <tr key={t.ref} className="ck" onClick={() => router.push(`/admin/transactions?ref=${t.ref}`)}><td className="mu">{dateTime(t.at)}</td><td className="b">{t.ref}</td><td>{t.merchant}</td><td>{t.method}</td><td className="r b">{rs(t.amt)}</td><td><Pill>{t.status}</Pill></td></tr>)}
          </tbody></table></div>
        )}
      </div>
    </>
  );
}
