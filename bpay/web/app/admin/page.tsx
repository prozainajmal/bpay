'use client';

import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import { Bars, CITY_XY, CountUp, Pill, PK_OUTLINE, Seg } from '@/components/ui';
import { num, rs, time } from '@/lib/format';
import { useStore } from '@/lib/store';

// Earlier history so charts have shape; today's bar adds recorded payments.
const BASE_TX = 3200;
const BASE_GMV = 4810000;

export default function Overview() {
  const s = useStore();
  const router = useRouter();
  const [range, setRange] = useState<'Today' | '7D' | '30D' | '90D'>('7D');
  const start = new Date();
  start.setHours(0, 0, 0, 0);
  const today = s.txns.filter((t) => t.at >= start.getTime());
  const ok = today.filter((t) => t.status === 'Success');
  const gmv = BASE_GMV + ok.reduce((a, t) => a + t.amt, 0);
  const count = BASE_TX + today.length;
  const failed = today.filter((t) => t.status === 'Failed' || t.status === 'Blocked').length;
  const success = ((count - failed - 45) / count) * 100;
  const thumb = today.filter((t) => t.method.startsWith('Thumb')).length;
  const online = s.terminals.filter((t) => t.status === 'Online').length;
  const fleet = s.terminals.filter((t) => t.status !== 'In warehouse' && t.status !== 'In transit').length;
  const blocked = 21 + today.filter((t) => t.status === 'Blocked').length;

  const kpis: [string, number, (n: number) => string, string, string][] = [
    ["Today's volume (GMV)", gmv, rs, '+8.2% vs last week', 'up'],
    ['Transactions', count, num, `${today.length} so far today`, 'up'],
    ['Success rate', success, (n) => `${n.toFixed(1)}%`, `${failed} failed or blocked today`, failed > 3 ? 'dn' : 'up'],
    ['Active merchants', 1240 + s.merchants.filter((m) => m.status === 'Active').length, num, '+37 this week', 'up'],
    ['Terminals online', online, (n) => `${Math.round(n)} / ${fleet}`, 'across the fleet', 'up'],
    ['Thumb Pay share', today.length ? (thumb / today.length) * 100 : 71, (n) => `${Math.round(n)}%`, 'of today’s payments', 'up'],
    ['Fraud attempts blocked', blocked, num, `${s.alerts.filter((a) => a.sev === 'Critical' && a.status !== 'Resolved').length} critical open`, 'dn'],
    ['NADRA verification cost', count * 3, rs, 'Rs 3 per check', 'mu'],
  ];

  const hourly = Array.from({ length: 10 }, (_, i) => 380000 + Math.sin(i * 0.9) * 140000 + i * 36000);
  const hourNow = new Date().getHours();
  const series = {
    Today: [...hourly.slice(0, 9), ok.reduce((a, t) => a + t.amt, 0) + 300000],
    '7D': [4.1, 4.6, 4.3, 4.9, 5.2, 4.7].map((v) => v * 1e6).concat([gmv]),
    '30D': Array.from({ length: 29 }, (_, i) => 3.6e6 + Math.sin(i * 0.7) * 7e5 + i * 36000).concat([gmv]),
    '90D': Array.from({ length: 12 }, (_, i) => 2.4e7 + Math.sin(i * 0.6) * 3.2e6 + i * 6e5).concat([gmv * 6]),
  }[range];

  const methods = ['Thumb Pay', 'Thumb + PIN', 'QR', 'Cash withdrawal'].map((m, i) => {
    const n = today.filter((t) => t.method === m).length;
    return { m, n, c: ['#0A6B5C', '#2FB89E', '#C8A24A', '#7C8A85'][i] };
  });
  const mTotal = Math.max(1, methods.reduce((a, x) => a + x.n, 0));

  const reasons: Record<string, number> = {};
  today.filter((t) => t.status === 'Failed' || t.status === 'Blocked').forEach((t) => (reasons[t.reason ?? 'Other'] = (reasons[t.reason ?? 'Other'] ?? 0) + 1));
  const rMax = Math.max(1, ...Object.values(reasons));

  const cityCount: Record<string, number> = {};
  s.terminals.forEach((t) => t.status !== 'In warehouse' && (cityCount[t.city] = (cityCount[t.city] ?? 0) + 1));
  const base: Record<string, number> = { Lahore: 412, Karachi: 368, Islamabad: 214, Faisalabad: 176, Peshawar: 142 };
  const clusters = Object.keys({ ...base, ...cityCount }).map((c) => ({ c, n: (base[c] ?? 0) + (cityCount[c] ?? 0) })).sort((a, b) => b.n - a.n);
  const cMax = clusters[0]?.n ?? 1;

  return (
    <>
      <div className="row sb wrap">
        <div>
          <h1 className="h1">Overview</h1>
          <p className="sub">{new Date().toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })} · live</p>
        </div>
        <span className="row mu b" style={{ fontSize: 12.5 }}>
          <span className="dot pulse" style={{ color: s.liveFeed ? 'var(--ok)' : 'var(--mu)' }} /> {s.liveFeed ? 'Live feed on' : 'Live feed paused'}
        </span>
      </div>
      <div className="row wrap" style={{ gap: 8 }}>
        {[['NADRA BVS', 780, 'Operational'], ['Raast', 210, 'Operational'], ['Partner Bank', 340, 'Operational'], ['SMS gateway', 1240, 'Degraded']].map(([n, ms, st]) => (
          <div className="hs" key={n as string}>
            <span className="dot" style={{ color: st === 'Operational' ? 'var(--ok)' : 'var(--wa)' }} />
            {n} <span className="mu num">{ms} ms</span> <Pill tone={st === 'Operational' ? 'p-ok' : 'p-wa'}>{st as string}</Pill>
          </div>
        ))}
      </div>
      <div className="grid g-kpi">
        {kpis.map(([l, v, f, d, c]) => (
          <div className="card kpi" key={l} style={{ gap: 6 }}>
            <span className="l">{l}</span>
            <span className="v"><CountUp value={v} format={f} /></span>
            <span className={`delta ${c}`}>{d}</span>
          </div>
        ))}
      </div>
      <div className="grid g-2">
        <div className="card">
          <div className="row sb wrap">
            <h3>Volume over time</h3>
            <Seg options={['Today', '7D', '30D', '90D'] as const} value={range} onChange={setRange} />
          </div>
          <div className="row sb">
            <span className="num b" style={{ fontSize: 20 }}>{rs(series.reduce((a, b) => a + b, 0))}</span>
            <span className="mu" style={{ fontSize: 12 }}>Peak {rs(Math.max(...series))}</span>
          </div>
          <Bars values={series} labels={[range === 'Today' ? `${hourNow - 9 > 0 ? hourNow - 9 : 8}:00` : `${range} ago`, 'Now']} />
        </div>
        <div className="card">
          <h3>Payment method split · today</h3>
          <div style={{ display: 'flex', height: 18, borderRadius: 99, overflow: 'hidden', gap: 2 }}>
            {methods.map((m) => <div key={m.m} style={{ width: `${(m.n / mTotal) * 100}%`, background: m.c }} />)}
          </div>
          {methods.map((m) => (
            <div className="row sb" key={m.m} style={{ fontSize: 13 }}>
              <span className="row" style={{ gap: 8 }}><span style={{ width: 10, height: 10, borderRadius: 3, background: m.c }} />{m.m}</span>
              <span className="num b">{m.n} · {Math.round((m.n / mTotal) * 100)}%</span>
            </div>
          ))}
          <h3 style={{ marginTop: 6 }}>Failures and blocks · today</h3>
          {Object.keys(reasons).length === 0 && <span className="hint">No failed payments yet today.</span>}
          {Object.entries(reasons).map(([r, n]) => (
            <div className="col" key={r} style={{ gap: 4 }}>
              <div className="row sb" style={{ fontSize: 12.5 }}><span>{r}</span><span className="num b">{n}</span></div>
              <div className="hb"><div style={{ width: `${(n / rMax) * 100}%`, background: 'var(--er)' }} /></div>
            </div>
          ))}
        </div>
      </div>
      <div className="grid g-2">
        <div className="card">
          <div className="row sb"><h3>Live transactions</h3><Link href="/admin/transactions" className="lnk">All transactions</Link></div>
          <div style={{ overflowX: 'auto' }}>
            <table className="tbl">
              <thead><tr><th>Time</th><th>Reference</th><th>Merchant</th><th>Method</th><th className="r">Amount</th><th>Status</th></tr></thead>
              <tbody>
                {s.txns.slice(0, 8).map((t, i) => (
                  <tr key={t.ref} className={i === 0 ? 'ck nw' : 'ck'} onClick={() => router.push(`/admin/transactions?ref=${t.ref}`)}>
                    <td className="mu">{time(t.at)}</td><td className="b">{t.ref}</td><td>{t.merchant}</td><td>{t.method}</td><td className="r b">{rs(t.amt)}</td><td><Pill>{t.status}</Pill></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
        <div className="card">
          <div className="row sb"><h3>Terminals by city</h3><span className="mu" style={{ fontSize: 12.5 }}>{online} of {fleet} devices online</span></div>
          <div className="row wrap" style={{ alignItems: 'flex-start', gap: 16 }}>
            <svg viewBox="0 0 360 300" style={{ flex: '1 1 240px', maxWidth: 420, height: 'auto' }} role="img" aria-label="Map of Pakistan with terminal clusters">
              <polygon points={PK_OUTLINE} style={{ fill: 'var(--sf2)', stroke: 'var(--ln)', strokeWidth: 2 }} />
              {clusters.map(({ c, n }) => CITY_XY[c] && (
                <g key={c}>
                  <circle cx={CITY_XY[c][0]} cy={CITY_XY[c][1]} r={6 + n / 24} style={{ fill: 'var(--pr)', fillOpacity: 0.22, stroke: 'var(--pr)' }} />
                  <circle cx={CITY_XY[c][0]} cy={CITY_XY[c][1]} r={4} style={{ fill: 'var(--pr)' }} />
                </g>
              ))}
            </svg>
            <div className="col" style={{ flex: '1 1 160px', gap: 8 }}>
              {clusters.slice(0, 7).map(({ c, n }) => (
                <div className="col" key={c} style={{ gap: 4 }}>
                  <div className="row sb" style={{ fontSize: 13 }}><span className="b">{c}</span><span className="num mu">{n}</span></div>
                  <div className="hb"><div style={{ width: `${(n / cMax) * 100}%` }} /></div>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>
    </>
  );
}
