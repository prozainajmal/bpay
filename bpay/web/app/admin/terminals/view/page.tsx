'use client';

import Link from 'next/link';
import { useSearchParams, useRouter } from 'next/navigation';
import { Suspense } from 'react';
import Icon from '@/components/Icon';
import { Bars, Empty, KV, Pill, useUI } from '@/components/ui';
import { dateTime, rs, time } from '@/lib/format';
import { findTerminal, patchTerminal, useStore } from '@/lib/store';
import type { Terminal } from '@/lib/types';

export default function Page() {
  return (
    <Suspense>
      <TerminalDetail />
    </Suspense>
  );
}

function TerminalDetail() {
  const id = useSearchParams().get('id') ?? '';
  const s = useStore();
  const router = useRouter();
  const { confirm, toast } = useUI();
  const t = findTerminal(s, decodeURIComponent(id));
  if (!t) return <Empty title="Terminal not found"><Link href="/admin/terminals" className="lnk">Back to terminals</Link></Empty>;
  const txns = s.txns.filter((x) => x.term === t.id).slice(0, 8);

  const act = async (title: string, body: string, done: string, patch: Partial<Terminal> | null, danger = false) => {
    const r = await confirm({ title, body, ok: title.split(' ')[0].replace('?', ''), danger, reason: danger ? 'Reason' : undefined });
    if (!r) return;
    patchTerminal(t.id, { ...(patch ?? {}), location: patch?.location ?? t.location }, `${title.replace('?', '')} ${t.id}`, r.reason);
    toast(done);
  };

  return (
    <>
      <Link href="/admin/terminals" className="lnk"><Icon n="left" s={16} /> Terminals</Link>
      <div className="row sb wrap">
        <div>
          <h1 className="h1">{t.id}</h1>
          <div className="row wrap" style={{ gap: 8, marginTop: 4 }}><Pill>{t.status}</Pill><span className="mu" style={{ fontSize: 13 }}>{t.model} · {t.serial} · {t.merchant}</span></div>
        </div>
        <div className="row wrap">
          {t.status === 'Locked' ? (
            <button className="btn b-pr" onClick={() => act('Unlock terminal?', 'The terminal can accept payments again.', `${t.id} unlocked`, { status: 'Online', seen: 'Just now' })}><Icon n="unlock" s={16} /> Unlock</button>
          ) : (
            <button className="btn b-de" disabled={!t.mid} onClick={() => act('Lock terminal?', 'The terminal stops accepting payments immediately and shows "Locked by BPay".', `${t.id} locked`, { status: 'Locked' }, true)}><Icon n="lock" s={16} /> Lock</button>
          )}
          <button className="btn b-ou" disabled={!t.mid} onClick={() => act('Reboot terminal?', 'Takes about 40 seconds. Any payment in progress is cancelled.', `${t.id} rebooted and back online`, { status: t.status === 'Offline' ? 'Online' : t.status, seen: 'Just now' })}><Icon n="power" s={16} /> Reboot</button>
          <button className="btn b-ou" disabled={t.ver === '3.2.1'} onClick={() => act('Push app update?', 'Installs POS app 3.2.1 at the next idle moment.', `${t.id} updated to 3.2.1`, { ver: '3.2.1' })}><Icon n="download" s={16} /> Push update</button>
          <button className="btn b-ou" onClick={() => act('Run sensor diagnostic?', 'Checks fingerprint sensor quality and liveness detection.', 'Diagnostic passed: sensor quality 97%, liveness OK', { sensor: 'OK' })}><Icon n="scan" s={16} /> Sensor diagnostic</button>
          <button className="btn b-ou" style={{ color: 'var(--er)' }} disabled={!t.mid} onClick={() => act('Unassign terminal?', `The terminal is removed from ${t.merchant} and must be returned to the warehouse.`, `${t.id} unassigned`, { status: 'In warehouse', merchant: '—', mid: '', seen: 'Return pending', dispatch: undefined, location: [{ at: Date.now(), text: 'Unassigned · return to warehouse' }, ...t.location] }, true)}>Unassign</button>
        </div>
      </div>
      <div className="grid g-3">
        <div className="card"><h3>Device</h3><div>
          <KV k="Merchant" v={t.mid ? <Link className="lnk" href={`/admin/merchants/view?id=${t.mid}`}>{t.merchant}</Link> : '—'} />
          <KV k="App version" v={t.ver} /><KV k="Battery" v={`${t.bat}%`} /><KV k="Signal" v={`${t.sig}/4`} /><KV k="Fingerprint sensor" v={t.sensor} /><KV k="Paper" v={t.paper} /><KV k="Last seen" v={t.seen} />
        </div>
          <div className="row">
            <button className="btn sm b-ou" onClick={() => { patchTerminal(t.id, { paper: 'OK' }, `Marked paper replaced on ${t.id}`); toast('Paper roll marked as replaced'); }}>Paper replaced</button>
          </div>
        </div>
        <div className="card"><h3>Battery, last 24 hours</h3><Bars height={140} values={[82, 80, 79, 77, 76, 74, 90, 97, 100, 98, 95, 93, 90, 88, 86, 85, 84, 83, 82, 82, 81, 82, 82, t.bat]} labels={['Yesterday', 'Now']} /></div>
        <div className="card"><h3>Location history</h3>{t.location.map((l, i) => <div className="tl" key={i}><span className="tld" /><div><div className="b" style={{ fontSize: 13 }}>{dateTime(l.at)}</div><div className="mu" style={{ fontSize: 12.5 }}>{l.text}</div></div></div>)}</div>
      </div>
      <div className="card">
        <h3>Recent transactions</h3>
        {txns.length === 0 ? <p className="sub">No transactions on this device yet.</p> : (
          <div style={{ overflowX: 'auto' }}><table className="tbl"><thead><tr><th>Time</th><th>Reference</th><th>Customer</th><th>Method</th><th className="r">Amount</th><th>Status</th></tr></thead><tbody>
            {txns.map((x) => <tr key={x.ref} className="ck" onClick={() => router.push(`/admin/transactions?ref=${x.ref}`)}><td className="mu">{time(x.at)}</td><td className="b">{x.ref}</td><td>{x.cust}</td><td>{x.method}</td><td className="r b">{rs(x.amt)}</td><td><Pill>{x.status}</Pill></td></tr>)}
          </tbody></table></div>
        )}
      </div>
    </>
  );
}
