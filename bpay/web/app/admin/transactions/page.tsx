'use client';

import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { Suspense, useEffect, useState } from 'react';
import Icon from '@/components/Icon';
import { Empty, KV, Pill, useUI } from '@/components/ui';
import { dateTime, downloadCsv, parseAmount, rs, time } from '@/lib/format';
import { openCase, recordTransaction, setTxnStatus, useStore } from '@/lib/store';
import type { Txn } from '@/lib/types';

const RANGES = { Today: 1, Yesterday: 2, 'Last 7 days': 7, 'Last 30 days': 30 } as const;
const METHODS: Txn['method'][] = ['Thumb Pay', 'Thumb + PIN', 'QR', 'Cash withdrawal', 'Cash deposit'];

export default function Page() {
  return (
    <Suspense>
      <Transactions />
    </Suspense>
  );
}

function Transactions() {
  const sp = useSearchParams();
  const s = useStore();
  const router = useRouter();
  const { confirm, toast } = useUI();
  const empty = { range: 'Last 30 days' as keyof typeof RANGES, method: 'All methods', status: 'All statuses', city: 'All cities', merchant: 'All merchants', term: '', min: '', max: '' };
  const [f, setF] = useState(empty);
  const [drawer, setDrawer] = useState<string | null>(null);
  const [form, setForm] = useState<null | { cust: string; mid: string; method: Txn['method']; amt: string; pin: string; duress: boolean }>(null);
  const [result, setResult] = useState<Txn | null>(null);

  useEffect(() => {
    if (sp.get('ref')) setDrawer(sp.get('ref'));
    if (sp.get('new')) setForm({ cust: sp.get('cust') ?? 'C-100231', mid: 'BP-LHR-00418', method: 'Thumb Pay', amt: '2350', pin: '', duress: false });
  }, [sp]);

  const set = (k: keyof typeof f) => (e: { target: { value: string } }) => setF({ ...f, [k]: e.target.value });
  const start = new Date();
  start.setHours(0, 0, 0, 0);
  const from = start.getTime() - (RANGES[f.range] - 1) * 86400000;
  const to = f.range === 'Yesterday' ? start.getTime() : Infinity;
  const min = parseAmount(f.min), max = parseAmount(f.max) || Infinity;
  const list = s.txns.filter((t) =>
    t.at >= (f.range === 'Yesterday' ? start.getTime() - 86400000 : from) && t.at < to &&
    (f.method === 'All methods' || t.method === f.method) && (f.status === 'All statuses' || t.status === f.status) &&
    (f.city === 'All cities' || t.city === f.city) && (f.merchant === 'All merchants' || t.merchant === f.merchant) &&
    (!f.term || t.term.toLowerCase().includes(f.term.toLowerCase())) && t.amt >= min && t.amt <= max);
  const dx = s.txns.find((t) => t.ref === drawer);
  const cities = Array.from(new Set(s.txns.map((t) => t.city)));
  const merchants = Array.from(new Set(s.merchants.map((m) => m.name)));

  const sel = (k: keyof typeof f, opts: string[], label: string, w = '1 1 140px') => (
    <label className="fld" style={{ flex: w }}><span className="lb">{label}</span><select className="in" value={f[k]} onChange={set(k)}>{opts.map((o) => <option key={o}>{o}</option>)}</select></label>
  );

  const steps = (t: Txn): [string, string][] => {
    const base = [
      ['POS request received', `${time(t.at)} · 0 ms`],
      ['Liveness check', t.reason?.includes('Fake') ? 'Failed · fake finger' : 'Passed · +120 ms'],
    ] as [string, string][];
    if (t.status === 'Blocked') return [...base, ['Stopped by rules', t.reason ?? 'Blocked']];
    const thumb = t.method.startsWith('Thumb') || t.method.startsWith('Cash');
    const mid: [string, string][] = thumb ? [[`NADRA biometric match`, `${t.nadraMs} ms`], ['BPay registry lookup', '+45 ms']] : [['PIN verified in app', '+900 ms']];
    if (t.status === 'Failed') return [...base, ...mid.slice(0, 1), ['Declined', t.reason ?? 'Failed']];
    return [...base, ...mid, ['Customer wallet debited', '+60 ms'], ['Merchant credited', '+30 ms'], ['Settlement', t.status === 'Success' ? 'Tonight’s batch at 11:00 PM' : t.status]];
  };

  return (
    <>
      <div className="row sb wrap">
        <div><h1 className="h1">Transactions</h1><p className="sub">{list.length} transactions</p></div>
        <div className="row wrap">
          <button className="btn b-ou" onClick={() => { downloadCsv('bpay-transactions.csv', [['Reference', 'Time', 'Customer', 'Merchant', 'Terminal', 'Method', 'City', 'Amount', 'Risk', 'Status', 'Reason'], ...list.map((t) => [t.ref, dateTime(t.at), t.cust, t.merchant, t.term, t.method, t.city, t.amt, t.risk, t.status, t.reason ?? ''])]); toast(`Exported ${list.length} rows`); }}><Icon n="download" s={16} /> Export CSV</button>
          <button className="btn b-pr" onClick={() => { setForm({ cust: 'C-100231', mid: 'BP-LHR-00418', method: 'Thumb Pay', amt: '', pin: '', duress: false }); setResult(null); }}><Icon n="plus" s={16} /> Record payment</button>
        </div>
      </div>

      {form && (
        <div className="card" style={{ border: '2px solid var(--pr)' }}>
          <div className="row sb"><h3>Record a payment</h3><button className="ib" onClick={() => setForm(null)} aria-label="Close"><Icon n="close" /></button></div>
          <p className="sub">Runs through the same rules as a real payment: merchant and terminal status, frozen customers, the Rs {s.limits.pin.toLocaleString('en-US')} PIN threshold, the Rs {s.limits.cap.toLocaleString('en-US')} cap, daily limits and balance.</p>
          <div className="grid g-3">
            <label className="fld"><span className="lb">Customer</span><select className="in" value={form.cust} onChange={(e) => setForm({ ...form, cust: e.target.value })}><option value="">Unregistered payer</option>{s.customers.map((c) => <option key={c.id} value={c.id}>{c.name} · {rs(c.bal)} · {c.thumb}{c.blocked ? ' · blocked' : ''}</option>)}</select></label>
            <label className="fld"><span className="lb">Merchant</span><select className="in" value={form.mid} onChange={(e) => setForm({ ...form, mid: e.target.value })}>{s.merchants.map((m) => <option key={m.id} value={m.id}>{m.name} · {m.status}</option>)}</select></label>
            <label className="fld"><span className="lb">Method</span><select className="in" value={form.method} onChange={(e) => setForm({ ...form, method: e.target.value as Txn['method'] })}>{METHODS.map((m) => <option key={m}>{m}</option>)}</select></label>
            <label className="fld"><span className="lb">Amount (Rs)</span><input className="in num" autoFocus value={form.amt} onChange={(e) => setForm({ ...form, amt: e.target.value })} placeholder="2,350" /></label>
            {form.method.startsWith('Thumb') && parseAmount(form.amt) > s.limits.pin && <label className="fld"><span className="lb">BPay PIN entered on POS</span><input className="in" type="password" maxLength={4} value={form.pin} onChange={(e) => setForm({ ...form, pin: e.target.value })} placeholder="Demo PIN 1234" /></label>}
            {form.method.startsWith('Thumb') && <label className="row" style={{ alignSelf: 'end', height: 42 }}><input type="checkbox" checked={form.duress} onChange={(e) => setForm({ ...form, duress: e.target.checked })} /> Customer used their duress finger</label>}
          </div>
          <div className="row wrap">
            <button className="btn b-pr" onClick={() => {
              const amt = parseAmount(form.amt);
              if (!amt) return toast('Enter an amount');
              const t = recordTransaction({ custId: form.cust, mid: form.mid, method: form.method, amt, pin: form.method.startsWith('Thumb') && amt > s.limits.pin ? form.pin : undefined, duress: form.duress });
              setResult(t);
              toast(t.status === 'Success' ? `${t.ref} recorded · ${rs(amt)}` : `${t.ref} ${t.status.toLowerCase()}: ${t.reason}`);
            }}><Icon n="thumb" s={16} /> Run payment</button>
            {result && (
              <span className="row" style={{ gap: 8 }}>
                <Pill>{result.status}</Pill>
                <button className="lnk" onClick={() => setDrawer(result.ref)}>{result.ref}</button>
                {result.reason && <span className="mu">{result.reason}</span>}
              </span>
            )}
          </div>
        </div>
      )}

      <div className="card" style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 10, padding: 14 }}>
        {sel('range', Object.keys(RANGES), 'Date')}
        {sel('method', ['All methods', ...METHODS], 'Method')}
        {sel('status', ['All statuses', 'Success', 'Failed', 'Blocked', 'Refunded', 'Reversed', 'Flagged'], 'Status')}
        {sel('city', ['All cities', ...cities], 'City')}
        {sel('merchant', ['All merchants', ...merchants], 'Merchant', '1 1 180px')}
        <label className="fld" style={{ flex: '1 1 110px' }}><span className="lb">Terminal</span><input className="in" value={f.term} onChange={set('term')} placeholder="T-0042" /></label>
        <label className="fld" style={{ flex: '1 1 100px' }}><span className="lb">Min Rs</span><input className="in num" value={f.min} onChange={set('min')} placeholder="0" /></label>
        <label className="fld" style={{ flex: '1 1 100px' }}><span className="lb">Max Rs</span><input className="in num" value={f.max} onChange={set('max')} placeholder="25,000" /></label>
        <button className="btn b-gh" style={{ alignSelf: 'end' }} onClick={() => setF(empty)}>Clear</button>
      </div>

      {list.length === 0 ? <Empty title="No transactions match these filters"><button className="btn b-ou" onClick={() => setF(empty)}>Clear filters</button></Empty> : (
        <div className="tw">
          <table className="tbl">
            <thead><tr><th>Time</th><th>Reference</th><th>Customer</th><th>Merchant</th><th>Terminal</th><th>Method</th><th>City</th><th className="r">Amount</th><th>Risk</th><th>Status</th></tr></thead>
            <tbody>
              {list.slice(0, 100).map((t) => (
                <tr key={t.ref} className="ck" onClick={() => setDrawer(t.ref)}>
                  <td className="mu">{dateTime(t.at)}</td><td className="b">{t.ref}</td><td>{t.cust}</td><td>{t.merchant}</td><td>{t.term}</td><td>{t.method}</td><td>{t.city}</td><td className="r b">{rs(t.amt)}</td>
                  <td><Pill tone={t.risk >= 70 ? 'p-er' : t.risk >= 30 ? 'p-wa' : 'p-ok'}>{t.risk}</Pill></td><td><Pill>{t.status}</Pill></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {dx && (
        <>
          <div className="ov" style={{ padding: 0 }} onClick={() => setDrawer(null)} />
          <aside className="drw" aria-label="Transaction detail">
            <div className="row sb" style={{ padding: '18px 24px', borderBottom: '1px solid var(--ln)' }}>
              <div><div className="b" style={{ fontSize: 18 }}>{dx.ref}</div><div className="mu" style={{ fontSize: 12.5 }}>{dateTime(dx.at)}</div></div>
              <button className="ib" onClick={() => setDrawer(null)} aria-label="Close"><Icon n="close" /></button>
            </div>
            <div className="drwb">
              <div className="row sb"><span className="num b" style={{ fontSize: 30 }}>{rs(dx.amt)}</span><Pill>{dx.status}</Pill></div>
              {dx.reason && <div className="chk" style={{ background: dx.status === 'Success' ? 'var(--sf2)' : 'var(--ers)', color: dx.status === 'Success' ? 'inherit' : 'var(--er)' }}><Icon n="alert" />{dx.reason}</div>}
              <div>
                <KV k="Customer" v={dx.custId.startsWith('C-') ? <Link className="lnk" href={`/admin/customers/view?id=${dx.custId}`}>{dx.cust}</Link> : dx.cust} />
                <KV k="Merchant" v={<Link className="lnk" href={`/admin/merchants/view?id=${dx.mid}`}>{dx.merchant}</Link>} />
                <KV k="Method" v={dx.method} />
                <KV k="Device" v={dx.term !== '—' ? <Link className="lnk" href={`/admin/terminals/view?id=${dx.term}`}>{dx.term}</Link> : '—'} />
                <KV k="Location" v={dx.city} />
                <KV k="Risk score" v={<Pill tone={dx.risk >= 70 ? 'p-er' : dx.risk >= 30 ? 'p-wa' : 'p-ok'}>{dx.risk} / 100</Pill>} />
              </div>
              <div className="col">
                <span className="lb">Timeline</span>
                {steps(dx).map(([t, d]) => <div className="tl" key={t}><span className="tld" /><div className="row sb" style={{ flex: 1 }}><span className="b" style={{ fontSize: 13 }}>{t}</span><span className="num mu" style={{ fontSize: 12, fontWeight: 700 }}>{d}</span></div></div>)}
              </div>
              <div className="row wrap">
                {(['Refunded', 'Reversed', 'Flagged'] as const).map((st) => (
                  <button key={st} className="btn b-ou" disabled={dx.status === st || (st !== 'Flagged' && dx.status !== 'Success')} onClick={async () => {
                    const verb = { Refunded: 'Refund', Reversed: 'Reverse', Flagged: 'Flag' }[st];
                    const r = await confirm({ title: `${verb} ${dx.ref}?`, body: st === 'Refunded' ? `Returns ${rs(dx.amt)} to the customer wallet and debits the merchant at the next settlement.` : st === 'Reversed' ? 'Fully reverses the transaction on both sides now.' : 'Marks this transaction for risk review.', reason: 'Reason', danger: st !== 'Flagged', ok: verb });
                    if (r) { setTxnStatus(dx.ref, st, r.reason); toast(`${dx.ref} ${st.toLowerCase()}`); }
                  }}>{{ Refunded: 'Refund', Reversed: 'Reverse', Flagged: 'Flag' }[st]}</button>
                ))}
                <button className="btn b-pr" onClick={() => { const id = openCase(`Review ${dx.ref}`, `${dx.merchant} · ${dx.term}`, dx.risk >= 70 ? 'High' : 'Medium', dx.ref); toast(`${id} opened`); router.push(`/admin/fraud?case=${id}`); }}>Open case</button>
              </div>
            </div>
          </aside>
        </>
      )}
    </>
  );
}
