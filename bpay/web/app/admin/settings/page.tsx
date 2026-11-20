'use client';

import { useState } from 'react';
import Icon from '@/components/Icon';
import { Chips, KV, Pill, Tabs, useUI } from '@/components/ui';
import { dateTime, parseAmount, rs } from '@/lib/format';
import { audit, resetData, update, useStore } from '@/lib/store';

const TABS = ['Users & roles', 'Audit log', 'Platform limits', 'Notification templates', 'Integrations', 'System'] as const;
const ROLES = ['Super Admin', 'Operations', 'KYC Reviewer', 'Risk Analyst', 'Finance', 'Support'];
const PERMS = ['View dashboard', 'Manage merchants', 'Approve KYC', 'Lock terminals', 'Freeze customers', 'Reveal PII', 'Refund / reverse', 'Edit pricing', 'Edit platform limits', 'Manage users'];
const DEFAULTS: Record<string, number[]> = { Operations: [0, 1, 3], 'KYC Reviewer': [0, 2], 'Risk Analyst': [0, 3, 4, 5, 6], Finance: [0, 6, 7], Support: [0, 4] };
const USERS = [['Sana Malik', 'sana.malik@bpay.pk', 'Super Admin'], ['Hira Shah', 'hira.shah@bpay.pk', 'KYC Reviewer'], ['Omar Farooq', 'omar.farooq@bpay.pk', 'Risk Analyst'], ['Bilal Ahmed', 'bilal.ahmed@bpay.pk', 'Operations'], ['Mehwish Tariq', 'mehwish.tariq@bpay.pk', 'Finance'], ['Danish Anwar', 'danish.anwar@bpay.pk', 'Support']];

export default function Settings() {
  const s = useStore();
  const { confirm, toast } = useUI();
  const [tab, setTab] = useState<(typeof TABS)[number]>('Users & roles');
  const [aq, setAq] = useState('');
  const [lim, setLim] = useState({ pin: String(s.limits.pin), cap: String(s.limits.cap) });
  const [tpl, setTpl] = useState(Object.keys(s.templates)[0]);
  const [draft, setDraft] = useState(s.templates[tpl]);
  const has = (r: string, p: string) => s.perms[`${r}|${p}`] ?? (r === 'Super Admin' || (DEFAULTS[r] ?? []).includes(PERMS.indexOf(p)));
  const audits = s.audit.filter((a) => !aq || (a.who + a.action + a.reason).toLowerCase().includes(aq.toLowerCase()));
  const pin = parseAmount(lim.pin), cap = parseAmount(lim.cap);
  const vars = ['{amount}', '{merchant}', '{date}', '{owner}', '{shop}', '{code}', '{otp}'];
  const sample = draft.replace('{amount}', 'Rs 2,350').replace('{merchant}', 'Al-Madina General Store').replace('{date}', '18 Nov 2026, 2:32 PM').replace('{owner}', 'Hassan').replace('{shop}', 'Hassan Medical Store').replace('{code}', '7K4-29Q').replace('{otp}', '000000');

  return (
    <>
      <h1 className="h1">Admin settings</h1>
      <Tabs tabs={TABS} value={tab} onChange={setTab} />

      {tab === 'Users & roles' && (
        <>
          <div className="tw"><table className="tbl"><thead><tr><th>Name</th><th>Email</th><th>Role</th><th>Status</th></tr></thead><tbody>
            {USERS.map(([n, e, r]) => <tr key={e}><td className="b">{n}</td><td className="mu">{e}</td><td><Pill tone="p-pr">{r}</Pill></td><td><Pill tone="p-ok">Active</Pill></td></tr>)}
          </tbody></table></div>
          <div className="card">
            <h3>Permissions matrix</h3>
            <div style={{ overflowX: 'auto' }}>
              <table className="tbl">
                <thead><tr><th>Permission</th>{ROLES.map((r) => <th key={r} style={{ textAlign: 'center' }}>{r}</th>)}</tr></thead>
                <tbody>
                  {PERMS.map((p) => (
                    <tr key={p}>
                      <td className="b">{p}</td>
                      {ROLES.map((r) => {
                        const on = has(r, p);
                        return (
                          <td key={r} style={{ textAlign: 'center' }}>
                            <button className={on ? 'box on' : 'box'} style={{ cursor: 'pointer' }} aria-label={`${p} for ${r}`} aria-pressed={on} onClick={() => {
                              if (r === 'Super Admin') return toast('Super Admin always has every permission');
                              update((d) => { d.perms[`${r}|${p}`] = !on; audit(d, `${on ? 'Removed' : 'Granted'} ${p} for ${r}`); });
                            }}>{on && <Icon n="check" s={14} w={3} />}</button>
                          </td>
                        );
                      })}
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </>
      )}

      {tab === 'Audit log' && (
        <>
          <label className="row" style={{ maxWidth: 420, background: 'var(--sf)', border: '1.5px solid var(--ln)', borderRadius: 11, padding: '0 10px', height: 40, color: 'var(--mu)' }}>
            <Icon n="filter" s={16} />
            <input style={{ border: 0, background: 'transparent', font: 'inherit', color: 'var(--tx)', flex: 1, outline: 'none' }} placeholder="Filter by person, action or reason" value={aq} onChange={(e) => setAq(e.target.value)} aria-label="Filter audit log" />
          </label>
          <div className="tw"><table className="tbl"><thead><tr><th>When</th><th>Who</th><th>Role</th><th>Action</th><th>Reason</th></tr></thead><tbody>
            {audits.map((a, i) => <tr key={i}><td className="mu">{dateTime(a.at)}</td><td className="b">{a.who}</td><td>{a.role}</td><td style={{ whiteSpace: 'normal' }}>{a.action}</td><td className="mu" style={{ whiteSpace: 'normal' }}>{a.reason}</td></tr>)}
          </tbody></table></div>
        </>
      )}

      {tab === 'Platform limits' && (
        <div className="card" style={{ maxWidth: 680 }}>
          <h3>Thumb Pay platform limits</h3>
          <p className="sub">These limits are enforced on every payment. Changes need a second Super Admin to approve.</p>
          <label className="fld"><span className="lb">Thumb only, up to (Rs)</span><input className="in num" value={lim.pin} onChange={(e) => setLim({ ...lim, pin: e.target.value })} /><span className="hint">Above this, the customer also enters their BPay PIN. Current: {rs(s.limits.pin)}</span></label>
          <label className="fld"><span className="lb">Thumb Pay maximum per payment (Rs)</span><input className="in num" value={lim.cap} onChange={(e) => setLim({ ...lim, cap: e.target.value })} /><span className="hint">Above this, Thumb Pay is not allowed. Current: {rs(s.limits.cap)}</span></label>
          {pin >= cap && <span className="err">The PIN threshold must be lower than the cap.</span>}
          <button className="btn b-pr" style={{ alignSelf: 'flex-start' }} disabled={(pin === s.limits.pin && cap === s.limits.cap) || pin >= cap || !!s.limits.pending} onClick={async () => {
            const r = await confirm({ title: 'Change platform limits?', body: `Thumb only up to ${rs(pin)}, thumb + PIN up to ${rs(cap)}. All terminals and customers are affected.`, reason: 'Reason for change', danger: true, ok: 'Submit for approval' });
            if (!r) return;
            update((d) => { d.limits.pending = { pin, cap, by: d.admin.user, at: Date.now() }; audit(d, `Requested limit change: PIN ${rs(pin)}, cap ${rs(cap)}`, r.reason); });
            toast('Submitted for second approval');
          }}>Review change</button>
          {s.limits.pending && (
            <div className="chk" style={{ background: 'var(--was)', flexWrap: 'wrap' }}>
              <span style={{ flex: 1 }}>Pending: PIN {rs(s.limits.pending.pin)}, cap {rs(s.limits.pending.cap)} · requested by {s.limits.pending.by}</span>
              <button className="btn sm b-pr" onClick={async () => {
                const r = await confirm({ title: 'Second approval', body: 'A different Super Admin must confirm this change.', field: { label: 'Second Super Admin email', value: '' }, reason: 'Approval note', ok: 'Approve change' });
                if (!r) return;
                if (!/@bpay\.pk$/.test(r.field.trim()) || r.field.trim() === 'sana.malik@bpay.pk') return toast('Enter a different Super Admin email (@bpay.pk)');
                update((d) => { const p = d.limits.pending!; d.limits = { pin: p.pin, cap: p.cap }; audit(d, `Approved limit change (second approver: ${r.field.trim()})`, r.reason); });
                toast('Limits changed. New payments use them now.');
              }}>Second approval</button>
              <button className="btn sm b-ou" onClick={() => update((d) => { d.limits.pending = undefined; audit(d, 'Cancelled limit change'); })}>Cancel</button>
            </div>
          )}
        </div>
      )}

      {tab === 'Notification templates' && (
        <>
          <Chips options={Object.keys(s.templates)} value={tpl} onChange={(k) => { setTpl(k); setDraft(s.templates[k]); }} />
          <div className="card" style={{ maxWidth: 760 }}>
            <h3>{tpl} · SMS</h3>
            <textarea className="in" rows={4} value={draft} onChange={(e) => setDraft(e.target.value)} />
            <div className="row sb wrap">
              <div className="row wrap" style={{ gap: 6 }}>{vars.map((v) => <button key={v} className="chip" onClick={() => setDraft(`${draft} ${v}`)}>{v}</button>)}</div>
              <span className={draft.length > 160 ? 'err num' : 'mu num'} style={{ fontSize: 12 }}>{draft.length} / 160 characters</span>
            </div>
            <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start' }}><span className="lb">Preview</span>{sample}</div>
            <button className="btn b-pr" style={{ alignSelf: 'flex-start' }} disabled={draft === s.templates[tpl]} onClick={() => { update((d) => { d.templates[tpl] = draft; audit(d, `Edited template ${tpl}`); }); toast('Template saved'); }}>Save template</button>
          </div>
        </>
      )}

      {tab === 'Integrations' && (
        <div className="grid g-3">
          {[['NADRA BVS', 'Biometric verification', 'Operational', '780 ms', 'nadra_live_••••••••3f21'], ['Raast', 'Instant payments', 'Operational', '210 ms', 'raast_prd_••••••••91ac'], ['Partner Bank', 'Settlement and custody', 'Operational', '340 ms', 'pb_api_••••••••0d77'], ['SMS gateway', 'OTP and alerts', 'Degraded', '1,240 ms', 'sms_key_••••••••c812']].map(([n, d, st, ms, key]) => (
            <div className="card" key={n}>
              <div className="row sb"><h3>{n}</h3><Pill tone={st === 'Operational' ? 'p-ok' : 'p-wa'}>{st}</Pill></div>
              <span className="sub">{d}</span>
              <div><KV k="Response time" v={ms} /><KV k="API key" v={key} /></div>
              <button className="btn b-ou" style={{ alignSelf: 'flex-start' }} onClick={() => toast(`${n} responded in ${ms}`)}>Test connection</button>
            </div>
          ))}
        </div>
      )}
      {tab === 'System' && (
        <div className="grid g-2">
          <div className="card">
            <h3>Live payment feed</h3>
            <p className="sub">Streams incoming terminal payments into Overview and Transactions.</p>
            <div className="row sb"><span>{s.liveFeed ? 'Streaming' : 'Paused'}</span><button className={s.liveFeed ? 'tg on' : 'tg'} role="switch" aria-checked={s.liveFeed} aria-label="Live payment feed" onClick={() => update((d) => { d.liveFeed = !d.liveFeed; audit(d, `${d.liveFeed ? 'Resumed' : 'Paused'} live payment feed`); })}><span /></button></div>
          </div>
          <div className="card">
            <h3>Data on this workstation</h3>
            <p className="sub">Restores merchants, customers, terminals and transactions to their original state.</p>
            <button className="btn b-ou" style={{ alignSelf: 'flex-start', color: 'var(--er)' }} onClick={async () => { if (await confirm({ title: 'Reset all data?', body: 'Everything stored on this workstation goes back to its original state. This cannot be undone.', ok: 'Reset', danger: true })) { resetData(); toast('Data reset'); } }}><Icon n="refresh" s={16} /> Reset all data</button>
          </div>
        </div>
      )}

    </>
  );
}
