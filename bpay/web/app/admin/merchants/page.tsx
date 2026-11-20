'use client';

import { useRouter } from 'next/navigation';
import { useState } from 'react';
import Icon from '@/components/Icon';
import { Chips, Empty, Pill, useUI } from '@/components/ui';
import { downloadCsv, rs } from '@/lib/format';
import { audit, update, useStore } from '@/lib/store';
import type { Merchant } from '@/lib/types';

type SortKey = 'name' | 'vol' | 'risk' | 'joined';
const PAGE = 8;

export default function Merchants() {
  const s = useStore();
  const router = useRouter();
  const { confirm, toast } = useUI();
  const [q, setQ] = useState('');
  const [status, setStatus] = useState<'All' | 'Active' | 'Pending' | 'Suspended' | 'Rejected'>('All');
  const [city, setCity] = useState('All cities');
  const [sort, setSort] = useState<SortKey>('vol');
  const [dir, setDir] = useState(-1);
  const [page, setPage] = useState(0);
  const [picked, setPicked] = useState<string[]>([]);

  const cities = ['All cities', ...Array.from(new Set(s.merchants.map((m) => m.city)))];
  const list = s.merchants
    .filter((m) => (status === 'All' || m.status === status || (status === 'Pending' && m.status.startsWith('Approved'))) && (city === 'All cities' || m.city === city) && (!q || (m.name + m.id + m.owner).toLowerCase().includes(q.toLowerCase())))
    .sort((a, b) => {
      const v = (m: Merchant) => (sort === 'joined' ? Date.parse(m.joined) : m[sort]);
      const x = v(a), y = v(b);
      return (typeof x === 'string' ? x.localeCompare(y as string) : (x as number) - (y as number)) * dir;
    });
  const pages = Math.max(1, Math.ceil(list.length / PAGE));
  const pg = Math.min(page, pages - 1);
  const rows = list.slice(pg * PAGE, pg * PAGE + PAGE);
  const terms = (id: string) => s.terminals.filter((t) => t.mid === id).length;
  const th = (k: SortKey, l: string) => (
    <button className="lnk" style={{ color: 'inherit' }} onClick={() => { setDir(sort === k ? -dir : -1); setSort(k); }}>
      {l} {sort === k ? (dir > 0 ? '↑' : '↓') : ''}
    </button>
  );
  const exportCsv = (ms: Merchant[]) => {
    downloadCsv('bpay-merchants.csv', [['ID', 'Name', 'City', 'Category', 'Status', 'KYC', 'Terminals', '30-day volume', 'Risk', 'Joined'], ...ms.map((m) => [m.id, m.name, m.city, m.cat, m.status, m.kyc, terms(m.id), m.vol, m.risk, m.joined])]);
    toast(`Exported ${ms.length} merchants`);
  };

  return (
    <>
      <div className="row sb wrap">
        <div><h1 className="h1">Merchants</h1><p className="sub">{list.length} merchants</p></div>
        <button className="btn b-ou" onClick={() => exportCsv(list)}><Icon n="download" s={16} /> Export CSV</button>
      </div>
      <div className="row wrap">
        <label className="row" style={{ flex: '1 1 240px', maxWidth: 360, background: 'var(--sf)', border: '1.5px solid var(--ln)', borderRadius: 11, padding: '0 10px', height: 40, color: 'var(--mu)' }}>
          <Icon n="search" s={16} />
          <input style={{ border: 0, background: 'transparent', font: 'inherit', color: 'var(--tx)', flex: 1, outline: 'none' }} placeholder="Name, ID or owner" value={q} onChange={(e) => { setQ(e.target.value); setPage(0); }} aria-label="Search merchants" />
        </label>
        <select className="in" style={{ width: 170 }} value={city} onChange={(e) => { setCity(e.target.value); setPage(0); }} aria-label="City">{cities.map((c) => <option key={c}>{c}</option>)}</select>
        <Chips options={['All', 'Active', 'Pending', 'Suspended', 'Rejected'] as const} value={status} onChange={(v) => { setStatus(v); setPage(0); }} />
      </div>
      {picked.length > 0 && (
        <div className="row wrap" style={{ background: 'var(--prs)', color: 'var(--prt)', padding: '8px 12px', borderRadius: 12 }}>
          <b>{picked.length} selected</b>
          <div style={{ flex: 1 }} />
          <button className="btn sm b-de" onClick={async () => {
            const r = await confirm({ title: `Suspend ${picked.length} merchants?`, body: 'Their terminals stop accepting payments immediately. Owners are notified by SMS.', reason: 'Reason for suspension', danger: true, ok: 'Suspend' });
            if (!r) return;
            update((d) => { d.merchants.forEach((m) => picked.includes(m.id) && (m.status = 'Suspended')); audit(d, `Suspended ${picked.length} merchants`, r.reason); });
            setPicked([]);
            toast('Merchants suspended');
          }}>Suspend</button>
          <button className="btn sm b-ou" onClick={async () => {
            const r = await confirm({ title: `Reactivate ${picked.length} merchants?`, reason: 'Reason', ok: 'Reactivate' });
            if (!r) return;
            update((d) => { d.merchants.forEach((m) => picked.includes(m.id) && m.status === 'Suspended' && (m.status = 'Active')); audit(d, `Reactivated ${picked.length} merchants`, r.reason); });
            setPicked([]);
            toast('Merchants reactivated');
          }}>Reactivate</button>
          <button className="btn sm b-ou" onClick={() => exportCsv(s.merchants.filter((m) => picked.includes(m.id)))}>Export</button>
          <button className="btn sm b-gh" onClick={() => setPicked([])}>Clear</button>
        </div>
      )}
      {rows.length === 0 ? <Empty title="No merchants match" sub="Try another filter." /> : (
        <div className="tw">
          <table className="tbl">
            <thead><tr><th><input type="checkbox" aria-label="Select page" checked={rows.every((r) => picked.includes(r.id))} onChange={(e) => setPicked(e.target.checked ? Array.from(new Set([...picked, ...rows.map((r) => r.id)])) : picked.filter((p) => !rows.some((r) => r.id === p)))} /></th><th>{th('name', 'Merchant')}</th><th>ID</th><th>City</th><th>Category</th><th>Status</th><th>KYC</th><th className="r">Terminals</th><th className="r">{th('vol', '30-day volume')}</th><th>{th('risk', 'Risk')}</th><th>{th('joined', 'Joined')}</th></tr></thead>
            <tbody>
              {rows.map((m) => (
                <tr key={m.id} className="ck" onClick={() => router.push(`/admin/merchants/view?id=${m.id}`)}>
                  <td onClick={(e) => e.stopPropagation()}><input type="checkbox" aria-label={`Select ${m.name}`} checked={picked.includes(m.id)} onChange={(e) => setPicked(e.target.checked ? [...picked, m.id] : picked.filter((p) => p !== m.id))} /></td>
                  <td className="b">{m.name}</td><td className="mu">{m.id}</td><td>{m.city}</td><td>{m.cat}</td><td><Pill>{m.status}</Pill></td><td>{m.kyc}</td><td className="r">{terms(m.id)}</td><td className="r b">{rs(m.vol)}</td>
                  <td><Pill tone={m.risk >= 70 ? 'p-er' : m.risk >= 30 ? 'p-wa' : 'p-ok'}>{m.risk}</Pill></td><td className="mu">{m.joined}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      <div className="row sb">
        <span className="mu" style={{ fontSize: 12.5 }}>Page {pg + 1} of {pages}</span>
        <div className="row"><button className="btn sm b-ou" disabled={pg === 0} onClick={() => setPage(pg - 1)}>Previous</button><button className="btn sm b-ou" disabled={pg >= pages - 1} onClick={() => setPage(pg + 1)}>Next</button></div>
      </div>
    </>
  );
}
