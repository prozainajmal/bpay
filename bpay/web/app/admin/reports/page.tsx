'use client';

import { useState } from 'react';
import Icon from '@/components/Icon';
import { Bars, useUI } from '@/components/ui';
import { downloadCsv, rs } from '@/lib/format';
import { audit, update, useStore } from '@/lib/store';

const REPORTS = [
  ['Daily volume', 'chart', 'Volume and count by merchant, from stored payments'],
  ['Merchant performance', 'store', 'Volume, success rate and risk per merchant'],
  ['Terminal uptime', 'pos', 'Status, battery and sensor health per terminal'],
  ['Fraud summary', 'shield', 'Alerts and blocked payments by type'],
  ['KYC funnel', 'file', 'Applied → approved → activated'],
  ['Customer growth', 'users', 'Customers, KYC level and Thumb Pay status'],
  ['Thumb Pay adoption', 'thumb', 'Share of payments made by thumb'],
] as const;

export default function Reports() {
  const s = useStore();
  const { confirm, toast } = useUI();
  const [sel, setSel] = useState<string | null>(null);

  let head: string[] = [];
  let rows: (string | number)[][] = [];
  let chart: number[] = [];
  if (sel === 'Daily volume' || sel === 'Merchant performance') {
    head = ['Merchant', 'Payments', 'Volume', 'Success rate', 'Risk'];
    rows = s.merchants.map((m) => {
      const t = s.txns.filter((x) => x.mid === m.id);
      const ok = t.filter((x) => x.status === 'Success');
      return [m.name, t.length, rs(ok.reduce((a, x) => a + x.amt, 0)), t.length ? `${Math.round((ok.length / t.length) * 100)}%` : '—', m.risk];
    });
    chart = s.merchants.map((m) => s.txns.filter((x) => x.mid === m.id && x.status === 'Success').reduce((a, x) => a + x.amt, 0));
  } else if (sel === 'Terminal uptime') {
    head = ['Terminal', 'Merchant', 'Status', 'Battery', 'Sensor', 'Uptime'];
    rows = s.terminals.map((t) => [t.id, t.merchant, t.status, `${t.bat}%`, t.sensor, t.status === 'Online' ? '99.2%' : t.status === 'Offline' ? '91.4%' : '—']);
    chart = s.terminals.map((t) => t.bat);
  } else if (sel === 'Fraud summary') {
    const types = Array.from(new Set(s.alerts.map((a) => a.type)));
    head = ['Type', 'Alerts', 'Open', 'Resolved'];
    rows = types.map((ty) => { const a = s.alerts.filter((x) => x.type === ty); return [ty, a.length, a.filter((x) => x.status !== 'Resolved').length, a.filter((x) => x.status === 'Resolved').length]; });
    chart = types.map((ty) => s.alerts.filter((x) => x.type === ty).length);
  } else if (sel === 'KYC funnel') {
    const a = s.applications;
    const f = [['Applied', a.length], ['In review or more info', a.filter((x) => x.status === 'In review' || x.status === 'More info').length], ['Approved', a.filter((x) => x.status === 'Approved').length], ['Device shipped', a.filter((x) => x.stage >= 4).length], ['Activated', a.filter((x) => x.stage >= 5).length], ['Rejected', a.filter((x) => x.status === 'Rejected').length]] as [string, number][];
    head = ['Stage', 'Applications'];
    rows = f;
    chart = f.map((x) => x[1]);
  } else if (sel === 'Customer growth' || sel === 'Thumb Pay adoption') {
    head = ['Customer', 'KYC', 'Thumb Pay', 'Thumb payments', 'Other payments'];
    rows = s.customers.map((c) => { const t = s.txns.filter((x) => x.custId === c.id); return [c.name, c.kyc, c.thumb, t.filter((x) => x.method.startsWith('Thumb')).length, t.filter((x) => !x.method.startsWith('Thumb')).length]; });
    chart = s.customers.map((c) => s.txns.filter((x) => x.custId === c.id).length);
  }

  if (!sel) {
    return (
      <>
        <div><h1 className="h1">Reports</h1><p className="sub">Reports are built from live data.</p></div>
        <div className="grid g-3">
          {REPORTS.map(([n, i, d]) => (
            <button key={n} className="card" style={{ textAlign: 'left', font: 'inherit', color: 'inherit', cursor: 'pointer', flexDirection: 'row', alignItems: 'center' }} onClick={() => setSel(n)}>
              <span className="av" style={{ width: 44, height: 44, borderRadius: 14 }}><Icon n={i} s={22} /></span>
              <span style={{ flex: 1 }}><span className="b" style={{ display: 'block' }}>{n}</span><span className="mu" style={{ fontSize: 12.5 }}>{d}</span></span>
              <Icon n="right" />
            </button>
          ))}
        </div>
      </>
    );
  }

  return (
    <>
      <button className="lnk" onClick={() => setSel(null)}><Icon n="left" s={16} /> Reports</button>
      <div className="row sb wrap">
        <div><h1 className="h1">{sel}</h1><p className="sub">Generated {new Date().toLocaleString('en-GB')}</p></div>
        <div className="row wrap">
          <button className="btn b-ou" onClick={() => { downloadCsv(`${sel.toLowerCase().replace(/\s/g, '-')}.csv`, [head, ...rows]); toast('CSV downloaded'); }}><Icon n="download" s={16} /> Export CSV</button>
          <button className="btn b-ou" onClick={() => window.print()}>Export PDF</button>
          <button className="btn b-pr" onClick={async () => { const r = await confirm({ title: `Schedule "${sel}"`, body: 'Sent every Monday at 8:00 AM as PDF.', field: { label: 'Send to (email)', value: 'ops-team@bpay.pk' }, ok: 'Schedule' }); if (r) { update((d) => audit(d, `Scheduled report ${sel} to ${r.field}`)); toast('Scheduled weekly delivery'); } }}><Icon n="clock" s={16} /> Schedule email</button>
        </div>
      </div>
      <div className="card"><Bars values={chart.length ? chart : [0]} /></div>
      <div className="tw">
        <table className="tbl">
          <thead><tr>{head.map((h) => <th key={h}>{h}</th>)}</tr></thead>
          <tbody>{rows.map((r, i) => <tr key={i}>{r.map((c, j) => <td key={j} className={j === 0 ? 'b' : ''}>{c}</td>)}</tr>)}</tbody>
        </table>
      </div>
    </>
  );
}
