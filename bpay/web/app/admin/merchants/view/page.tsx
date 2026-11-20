'use client';

import Link from 'next/link';
import { useSearchParams, useRouter } from 'next/navigation';
import { Suspense, useState } from 'react';
import Icon from '@/components/Icon';
import { Empty, KV, Pill, Tabs, useUI } from '@/components/ui';
import { dateTime, parseAmount, rs, time } from '@/lib/format';
import { findMerchant, patchMerchant, update, useStore } from '@/lib/store';

const TABS = ['Overview', 'KYC documents', 'Terminals', 'Transactions', 'Settlements', 'Limits & pricing', 'Notes & activity'] as const;

export default function Page() {
  return (
    <Suspense>
      <MerchantDetail />
    </Suspense>
  );
}

function MerchantDetail() {
  const id = useSearchParams().get('id') ?? '';
  const s = useStore();
  const router = useRouter();
  const { confirm, toast } = useUI();
  const [tab, setTab] = useState<(typeof TABS)[number]>('Overview');
  const [note, setNote] = useState('');
  const m = findMerchant(s, decodeURIComponent(id));
  if (!m) return <Empty title="Merchant not found"><Link href="/admin/merchants" className="lnk">Back to merchants</Link></Empty>;
  const terms = s.terminals.filter((t) => t.mid === m.id);
  const txns = s.txns.filter((t) => t.mid === m.id);
  const plan = s.plans.find((p) => p.name === m.plan);
  const app = m.appId ? s.applications.find((a) => a.id === m.appId) : undefined;

  return (
    <>
      <Link href="/admin/merchants" className="lnk"><Icon n="left" s={16} /> Merchants</Link>
      <div className="row sb wrap" style={{ alignItems: 'flex-start' }}>
        <div className="row">
          <span className="av" style={{ width: 52, height: 52, borderRadius: 16 }}><Icon n="store" s={26} /></span>
          <div>
            <h1 className="h1">{m.name}</h1>
            <div className="row wrap" style={{ gap: 8, marginTop: 4 }}><Pill>{m.status}</Pill><span className="mu" style={{ fontSize: 13 }}>{m.id} · {m.area}, {m.city} · joined {m.joined}</span></div>
          </div>
        </div>
        <div className="row wrap">
          <button className="btn b-ou" onClick={() => toast(`Calling ${m.owner} at ${m.phone}`)}><Icon n="phone" s={16} /> Contact</button>
          <button className="btn b-ou" onClick={async () => {
            const r = await confirm({ title: `Edit limits for ${m.name}`, body: 'Maximum volume this merchant can accept per day.', field: { label: 'Daily acceptance limit (Rs)', value: String(m.dailyLimit) }, reason: 'Reason', ok: 'Save limits' });
            if (r) { patchMerchant(m.id, { dailyLimit: parseAmount(r.field) }, `Changed daily limit for ${m.id} to Rs ${parseAmount(r.field).toLocaleString('en-US')}`, r.reason); toast('Limits updated'); }
          }}>Edit limits</button>
          <button className="btn b-ou" onClick={() => router.push(`/admin/terminals?tab=dispatch&mid=${m.id}`)}><Icon n="pos" s={16} /> Assign terminal</button>
          {m.status === 'Suspended' ? (
            <button className="btn b-pr" onClick={async () => { const r = await confirm({ title: `Reactivate ${m.name}?`, body: 'Terminals can accept payments again.', reason: 'Reason', ok: 'Reactivate' }); if (r) { patchMerchant(m.id, { status: 'Active' }, `Reactivated ${m.id}`, r.reason); toast(`${m.name} reactivated`); } }}>Reactivate</button>
          ) : m.status === 'Active' ? (
            <button className="btn b-de" onClick={async () => { const r = await confirm({ title: `Suspend ${m.name}?`, body: `All ${terms.length} terminal(s) stop accepting payments now. Pending settlements are held.`, reason: 'Reason for suspension', danger: true, ok: 'Suspend merchant' }); if (r) { patchMerchant(m.id, { status: 'Suspended' }, `Suspended ${m.id}`, r.reason); toast(`${m.name} suspended`); } }}>Suspend</button>
          ) : null}
        </div>
      </div>
      <Tabs tabs={TABS} value={tab} onChange={setTab} />

      {tab === 'Overview' && (
        <div className="grid g-3">
          <div className="card"><h3>Owner and contact</h3><div><KV k="Owner" v={m.owner} /><KV k="Phone" v={m.phone} /><KV k="Category" v={m.cat} /><KV k="KYC level" v={m.kyc} />{app && <KV k="Application" v={<Link className="lnk" href={`/admin/onboarding/view?id=${app.id}`}>{app.id}</Link>} />}</div></div>
          <div className="card"><h3>Address</h3><span>{m.area}, {m.city}</span>
            <div style={{ height: 140, borderRadius: 12, background: 'var(--sf2)', position: 'relative', overflow: 'hidden' }}>
              <span style={{ position: 'absolute', left: 0, right: 0, top: '45%', height: 12, background: 'var(--sf)' }} />
              <span style={{ position: 'absolute', top: 0, bottom: 0, left: '38%', width: 10, background: 'var(--sf)' }} />
              <span style={{ position: 'absolute', left: `${app?.pin.x ?? 50}%`, top: `${app?.pin.y ?? 50}%`, width: 22, height: 22, margin: '-22px 0 0 -11px', borderRadius: '99px 99px 99px 0', transform: 'rotate(-45deg)', background: 'var(--pr)', border: '2px solid var(--sf)' }} />
            </div>
          </div>
          <div className="card"><h3>Settlement and plan</h3><div><KV k="Settlement bank" v="Partner Bank" /><KV k="IBAN" v={m.iban} /><KV k="Commission plan" v={m.plan} /><KV k="30-day volume" v={rs(m.vol)} /><KV k="Risk score" v={`${m.risk} / 100`} /></div></div>
        </div>
      )}
      {tab === 'KYC documents' && (
        <div className="grid g-kpi">
          {[['card', 'CNIC front', 'NADRA verified'], ['card', 'CNIC back', 'Readable'], ['face', 'Selfie', `Face match ${app?.faceMatch ?? 96}%`], ['store', 'Shop photos (3)', 'Reviewed manually']].map(([i, t, r]) => (
            <div className="card" key={t}><div className="doc" style={{ height: 120 }}><Icon n={i} s={40} /></div><b>{t}</b><Pill tone="p-ok">{r}</Pill></div>
          ))}
        </div>
      )}
      {tab === 'Terminals' && (terms.length ? (
        <div className="tw"><table className="tbl"><thead><tr><th>Terminal</th><th>Model</th><th>Status</th><th>Battery</th><th>Sensor</th><th>Last seen</th></tr></thead><tbody>
          {terms.map((t) => <tr key={t.id} className="ck" onClick={() => router.push(`/admin/terminals/view?id=${t.id}`)}><td className="b">{t.id}</td><td>{t.model}</td><td><Pill>{t.status}</Pill></td><td>{t.bat}%</td><td><Pill>{t.sensor === 'OK' ? 'Pass' : 'Warning'}</Pill></td><td className="mu">{t.seen}</td></tr>)}
        </tbody></table></div>
      ) : <Empty title="No terminal assigned yet" sub="Assign one from warehouse stock."><button className="btn b-pr" onClick={() => router.push(`/admin/terminals?tab=dispatch&mid=${m.id}`)}>Assign terminal</button></Empty>)}
      {tab === 'Transactions' && (txns.length ? (
        <div className="tw"><table className="tbl"><thead><tr><th>Time</th><th>Reference</th><th>Customer</th><th>Method</th><th className="r">Amount</th><th>Status</th></tr></thead><tbody>
          {txns.map((t) => <tr key={t.ref} className="ck" onClick={() => router.push(`/admin/transactions?ref=${t.ref}`)}><td className="mu">{dateTime(t.at)}</td><td className="b">{t.ref}</td><td>{t.cust}</td><td>{t.method}</td><td className="r b">{rs(t.amt)}</td><td><Pill>{t.status}</Pill></td></tr>)}
        </tbody></table></div>
      ) : <Empty title="No transactions yet" />)}
      {tab === 'Settlements' && (
        <div className="tw"><table className="tbl"><thead><tr><th>Batch</th><th>Date</th><th className="r">Gross</th><th className="r">Fees</th><th className="r">Net</th><th>Status</th></tr></thead><tbody>
          {s.settlements.map((b, i) => { const g = Math.round(m.vol / 30) * (1 - i * 0.03); const fee = Math.round(g * ((plan?.mdr ?? 1) / 100)); return <tr key={b.id}><td className="b">{b.id}-{m.id.slice(-3)}</td><td>{b.date}</td><td className="r">{rs(g)}</td><td className="r">{rs(fee)}</td><td className="r b">{rs(g - fee)}</td><td><Pill>{b.st}</Pill></td></tr>; })}
        </tbody></table></div>
      )}
      {tab === 'Limits & pricing' && (
        <div className="grid g-3">
          <div className="card"><h3>Pricing</h3><div><KV k="Plan" v={m.plan} /><KV k="Thumb Pay MDR" v={`${plan?.mdr ?? '—'}%`} /><KV k="QR MDR" v={`${plan?.qr ?? '—'}%`} /><KV k="Terminal rent" v={plan ? `${rs(plan.rent)} / month` : '—'} /></div>
            <label className="fld"><span className="lb">Change plan</span><select className="in" value={m.plan} onChange={(e) => { patchMerchant(m.id, { plan: e.target.value }, `Moved ${m.id} to plan ${e.target.value}`); toast('Plan updated'); }}>{s.plans.map((p) => <option key={p.id}>{p.name}</option>)}</select></label>
          </div>
          <div className="card"><h3>Limits</h3><div><KV k="Per transaction (Thumb Pay)" v={rs(s.limits.cap)} /><KV k="PIN required above" v={rs(s.limits.pin)} /><KV k="Daily acceptance" v={rs(m.dailyLimit)} /><KV k="Cash withdrawal (agent)" v={`Rs ${s.agentCommission.withdrawal} per transaction`} /></div></div>
        </div>
      )}
      {tab === 'Notes & activity' && (
        <div className="card">
          <label className="fld"><span className="lb">Add a note</span><textarea className="in" rows={2} value={note} onChange={(e) => setNote(e.target.value)} placeholder="Visible to BPay staff only" /></label>
          <button className="btn b-pr" style={{ alignSelf: 'flex-start' }} disabled={!note.trim()} onClick={() => { update((d) => void findMerchant(d, m.id)!.notes.unshift({ who: d.admin.user, at: Date.now(), text: note.trim() })); setNote(''); toast('Note added'); }}>Add note</button>
          {[...m.notes, ...s.audit.filter((a) => a.action.includes(m.id)).map((a) => ({ who: a.who, at: a.at, text: `${a.action}${a.reason !== '—' ? ` — ${a.reason}` : ''}` }))].sort((a, b) => b.at - a.at).map((n, i) => (
            <div className="tl" key={i}><span className="tld" /><div><div className="b" style={{ fontSize: 13 }}>{n.who} <span className="mu" style={{ fontWeight: 600 }}>· {dateTime(n.at)}</span></div><div style={{ fontSize: 13.5 }}>{n.text}</div></div></div>
          ))}
        </div>
      )}
      <span className="hint">Last payment: {txns[0] ? `${time(txns[0].at)} · ${rs(txns[0].amt)}` : 'none yet'}</span>
    </>
  );
}
