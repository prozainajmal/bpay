'use client';

import { useState } from 'react';
import Icon from '@/components/Icon';
import { Chips, Pill, useUI } from '@/components/ui';
import { dateTime } from '@/lib/format';
import { update, useStore } from '@/lib/store';
import type { Ticket } from '@/lib/types';

export default function Support() {
  const s = useStore();
  const { toast } = useUI();
  const [sel, setSel] = useState(s.tickets[0]?.id);
  const [f, setF] = useState<'All' | 'Open' | 'Waiting' | 'Resolved'>('All');
  const [text, setText] = useState('');
  const [newT, setNewT] = useState<null | { from: string; kind: Ticket['kind']; cat: string; pri: Ticket['pri']; sub: string }>(null);
  const t = s.tickets.find((x) => x.id === sel) ?? s.tickets[0];
  const list = s.tickets.filter((x) => f === 'All' || x.st === f);
  const patch = (fn: (x: Ticket) => void) => update((d) => fn(d.tickets.find((x) => x.id === t.id)!));

  return (
    <>
      <div className="row sb wrap">
        <div><h1 className="h1">Support</h1><p className="sub">Tickets from customers and merchants</p></div>
        <button className="btn b-pr" onClick={() => setNewT({ from: '', kind: 'Customer', cat: 'Thumb Pay', pri: 'Medium', sub: '' })}><Icon n="plus" s={16} /> New ticket</button>
      </div>
      {newT && (
        <div className="card" style={{ border: '2px solid var(--pr)' }}>
          <div className="grid g-3">
            <label className="fld"><span className="lb">From</span><input className="in" value={newT.from} onChange={(e) => setNewT({ ...newT, from: e.target.value })} placeholder="Name or shop" /></label>
            <label className="fld"><span className="lb">Type</span><select className="in" value={newT.kind} onChange={(e) => setNewT({ ...newT, kind: e.target.value as Ticket['kind'] })}><option>Customer</option><option>Merchant</option></select></label>
            <label className="fld"><span className="lb">Category</span><select className="in" value={newT.cat} onChange={(e) => setNewT({ ...newT, cat: e.target.value })}>{['Thumb Pay', 'Account', 'Terminal', 'Settlement', 'Other'].map((c) => <option key={c}>{c}</option>)}</select></label>
            <label className="fld"><span className="lb">Priority</span><select className="in" value={newT.pri} onChange={(e) => setNewT({ ...newT, pri: e.target.value as Ticket['pri'] })}><option>High</option><option>Medium</option><option>Low</option></select></label>
            <label className="fld" style={{ gridColumn: 'span 2' }}><span className="lb">Subject and first message</span><input className="in" value={newT.sub} onChange={(e) => setNewT({ ...newT, sub: e.target.value })} /></label>
          </div>
          <div className="row">
            <button className="btn b-pr" disabled={!newT.from.trim() || !newT.sub.trim()} onClick={() => {
              let id = '';
              update((d) => { id = `TK-${5522 + d.tickets.length}`; d.tickets.unshift({ id, ...newT, st: 'Open', msgs: [{ who: newT.from, text: newT.sub, internal: false, at: Date.now() }] }); });
              setSel(id); setNewT(null); toast(`${id} created`);
            }}>Create ticket</button>
            <button className="btn b-se" onClick={() => setNewT(null)}>Cancel</button>
          </div>
        </div>
      )}
      <Chips options={['All', 'Open', 'Waiting', 'Resolved'] as const} value={f} onChange={setF} />
      <div className="row wrap" style={{ alignItems: 'flex-start', gap: 16 }}>
        <div className="tw" style={{ flex: '1 1 420px' }}>
          <table className="tbl">
            <thead><tr><th>Ticket</th><th>From</th><th>Category</th><th>Priority</th><th>Status</th></tr></thead>
            <tbody>
              {list.map((x) => (
                <tr key={x.id} className="ck" onClick={() => setSel(x.id)} style={x.id === t?.id ? { background: 'var(--prs)' } : undefined}>
                  <td><span className="b">{x.id}</span><span className="mu" style={{ display: 'block', fontSize: 12, whiteSpace: 'normal' }}>{x.sub}</span></td>
                  <td>{x.from}<span className="mu" style={{ display: 'block', fontSize: 12 }}>{x.kind}</span></td><td>{x.cat}</td><td><Pill>{x.pri}</Pill></td><td><Pill>{x.st}</Pill></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {t && (
          <div className="card" style={{ flex: '1 1 420px' }}>
            <div className="row sb wrap">
              <div><div className="mu b" style={{ fontSize: 12 }}>{t.id} · {t.kind} · {t.cat}</div><h3 style={{ fontSize: 17 }}>{t.sub}</h3></div>
              <div className="row">
                <select className="in" style={{ width: 110, height: 34 }} value={t.pri} onChange={(e) => patch((x) => void (x.pri = e.target.value as Ticket['pri']))} aria-label="Priority"><option>High</option><option>Medium</option><option>Low</option></select>
                <Pill>{t.st}</Pill>
              </div>
            </div>
            {t.msgs.map((m, i) => (
              <div key={i} style={{ borderRadius: 14, padding: '10px 12px', background: m.internal ? 'var(--was)' : 'var(--sf2)', border: m.internal ? '1px dashed var(--wa)' : undefined }}>
                <div className="b" style={{ fontSize: 12.5 }}>{m.who}{m.internal && ' · internal note'} <span className="mu" style={{ fontWeight: 600 }}>· {dateTime(m.at)}</span></div>
                <div style={{ fontSize: 13.5, lineHeight: 1.5 }}>{m.text}</div>
              </div>
            ))}
            <textarea className="in" rows={3} value={text} onChange={(e) => setText(e.target.value)} placeholder="Write a reply or an internal note" />
            <div className="row wrap">
              <button className="btn b-pr" disabled={!text.trim()} onClick={() => { patch((x) => { x.msgs.push({ who: s.admin.user, text: text.trim(), internal: false, at: Date.now() }); x.st = 'Waiting'; }); setText(''); toast('Reply sent'); }}>Send reply</button>
              <button className="btn b-ou" disabled={!text.trim()} onClick={() => { patch((x) => void x.msgs.push({ who: s.admin.user, text: text.trim(), internal: true, at: Date.now() })); setText(''); toast('Internal note added'); }}>Add internal note</button>
              {t.st !== 'Resolved' ? <button className="btn b-gh" onClick={() => { patch((x) => void (x.st = 'Resolved')); toast(`${t.id} resolved`); }}>Mark resolved</button> : <button className="btn b-gh" onClick={() => patch((x) => void (x.st = 'Open'))}>Reopen</button>}
            </div>
          </div>
        )}
      </div>
    </>
  );
}
