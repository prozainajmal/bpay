'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { ReactNode, useEffect, useRef, useState } from 'react';
import Icon from '@/components/Icon';
import { Logo, useUI } from '@/components/ui';
import { rs } from '@/lib/format';
import { tickLive, update, useStore } from '@/lib/store';

const NAV = [
  ['', 'grid', 'Overview'],
  ['merchants', 'store', 'Merchants'],
  ['onboarding', 'file', 'Onboarding & KYC'],
  ['terminals', 'pos', 'Terminals'],
  ['customers', 'users', 'Customers'],
  ['transactions', 'activity', 'Transactions'],
  ['fraud', 'shield', 'Fraud & risk'],
  ['settlements', 'bank', 'Settlements'],
  ['pricing', 'percent', 'Commission & pricing'],
  ['reports', 'chart', 'Reports'],
  ['support', 'chat', 'Support'],
  ['settings', 'sliders', 'Admin settings'],
] as const;

const IDLE_MS = 15 * 60 * 1000;

export default function AdminLayout({ children }: { children: ReactNode }) {
  const s = useStore();
  const path = usePathname();
  const { confirm } = useUI();
  const [mini, setMini] = useState(false);
  const [q, setQ] = useState('');
  const lastActive = useRef(Date.now());

  // Live feed: a walk-in payment every few seconds while signed in.
  useEffect(() => {
    if (!s.admin.authed || !s.liveFeed) return;
    const t = setInterval(tickLive, 5000);
    return () => clearInterval(t);
  }, [s.admin.authed, s.liveFeed]);

  // Session expiry after 15 minutes without activity.
  useEffect(() => {
    if (!s.admin.authed) return;
    const bump = () => (lastActive.current = Date.now());
    window.addEventListener('pointerdown', bump);
    window.addEventListener('keydown', bump);
    const t = setInterval(() => {
      if (Date.now() - lastActive.current > IDLE_MS) update((d) => void (d.admin = { ...d.admin, authed: false, expired: true }));
    }, 30000);
    return () => {
      window.removeEventListener('pointerdown', bump);
      window.removeEventListener('keydown', bump);
      clearInterval(t);
    };
  }, [s.admin.authed]);

  if (!s.admin.authed) return <Login />;

  const sec = path.split('/')[2] ?? '';
  const openAlerts = s.alerts.filter((a) => a.status !== 'Resolved').length;
  const pending = s.applications.filter((a) => a.status === 'Submitted' || a.status === 'In review').length;

  const Q = q.trim().toLowerCase();
  const results: { icon: string; title: string; sub: string; href: string }[] = [];
  if (Q.length > 1) {
    s.merchants.forEach((m) => (m.name + m.id + m.city).toLowerCase().includes(Q) && results.push({ icon: 'store', title: m.name, sub: `${m.id} · ${m.city}`, href: `/admin/merchants/view?id=${m.id}` }));
    s.customers.forEach((c) => (c.name + c.phone.replace(/\s/g, '') + c.cnic.slice(0, 5)).toLowerCase().includes(Q.replace(/\s/g, '')) && results.push({ icon: 'user', title: c.name, sub: `${c.id} · ${c.city}`, href: `/admin/customers/view?id=${c.id}` }));
    s.terminals.forEach((t) => (t.id + t.serial).toLowerCase().includes(Q) && results.push({ icon: 'pos', title: t.id, sub: `${t.merchant} · ${t.status}`, href: `/admin/terminals/view?id=${t.id}` }));
    s.applications.forEach((a) => (a.id + a.shop).toLowerCase().includes(Q) && results.push({ icon: 'file', title: a.shop, sub: `${a.id} · ${a.status}`, href: `/admin/onboarding/view?id=${a.id}` }));
    s.txns.forEach((t) => t.ref.toLowerCase().includes(Q) && results.push({ icon: 'activity', title: t.ref, sub: `${t.merchant} · ${rs(t.amt)}`, href: `/admin/transactions?ref=${t.ref}` }));
  }

  return (
    <div className="shell">
      <nav className={mini ? 'side mini' : 'side'} aria-label="Main">
        <div className="row" style={{ padding: '4px 8px 16px', gap: 10, color: '#fff' }}>
          <span style={{ width: 34, height: 34, borderRadius: 10, background: 'var(--pr)', color: 'var(--ac)', display: 'flex', alignItems: 'center', justifyContent: 'center', flex: 'none' }}>
            <Icon n="thumb" s={20} />
          </span>
          {!mini && <span style={{ fontWeight: 800, fontSize: 17 }}>BPay Admin</span>}
        </div>
        {NAV.map(([k, icon, label]) => {
          const cnt = k === 'fraud' ? openAlerts : k === 'onboarding' ? pending : 0;
          return (
            <Link key={k} href={`/admin${k ? '/' + k : ''}`} className={sec === k ? 'nv on' : 'nv'} title={label}>
              <Icon n={icon} s={19} />
              {!mini && label}
              {!mini && cnt > 0 && <span className="cnt">{cnt}</span>}
            </Link>
          );
        })}
        <div style={{ marginTop: 'auto' }}>
          <button className="nv" onClick={() => setMini(!mini)}>
            <Icon n={mini ? 'right' : 'left'} s={19} />
            {!mini && 'Collapse'}
          </button>
        </div>
      </nav>
      <div className="main">
        <div className="top">
          <div style={{ position: 'relative', flex: '1 1 260px', maxWidth: 520 }}>
            <label className="row" style={{ background: 'var(--bg)', border: '1.5px solid var(--ln)', borderRadius: 12, padding: '0 12px', height: 40, color: 'var(--mu)' }}>
              <Icon n="search" />
              <input style={{ border: 0, background: 'transparent', font: 'inherit', color: 'var(--tx)', flex: 1, outline: 'none' }} placeholder="Search merchants, customers, transactions, terminals" value={q} onChange={(e) => setQ(e.target.value)} aria-label="Global search" />
            </label>
            {results.length > 0 && (
              <div className="srch">
                {results.slice(0, 8).map((r) => (
                  <Link key={r.href + r.title} href={r.href} className="sr" onClick={() => setQ('')} style={{ color: 'inherit' }}>
                    <span className="av" style={{ width: 30, height: 30, borderRadius: 9 }}><Icon n={r.icon} s={16} /></span>
                    <span>
                      <span className="b" style={{ display: 'block', fontSize: 13 }}>{r.title}</span>
                      <span className="mu" style={{ fontSize: 12 }}>{r.sub}</span>
                    </span>
                  </Link>
                ))}
              </div>
            )}
            {Q.length > 1 && results.length === 0 && <div className="srch"><span className="mu" style={{ padding: 10, display: 'block' }}>No matches</span></div>}
          </div>
          <div style={{ flex: 1 }} />
          <button className="ib" onClick={() => update((d) => void (d.dark = !d.dark))} aria-label="Toggle theme"><Icon n={s.dark ? 'sun' : 'moon'} /></button>
          <Link href="/admin/fraud" className="ib" aria-label="Alerts" style={{ color: 'inherit' }}>
            <Icon n="bell" />
            {openAlerts > 0 && <span style={{ position: 'absolute', top: 7, right: 8, width: 8, height: 8, borderRadius: 99, background: 'var(--er)' }} />}
          </Link>
          <button
            className="row"
            style={{ border: 0, background: 'transparent', font: 'inherit', color: 'inherit', cursor: 'pointer', gap: 8 }}
            onClick={async () => {
              if (await confirm({ title: 'Sign out?', body: 'You will need your password and 2FA code to sign in again.', ok: 'Sign out' })) update((d) => void (d.admin = { ...d.admin, authed: false, expired: false }));
            }}
            title="Sign out"
          >
            <span className="av" style={{ borderRadius: 99 }}>SM</span>
            <span style={{ textAlign: 'left' }}>
              <span className="b" style={{ display: 'block', fontSize: 13 }}>{s.admin.user}</span>
              <span className="mu" style={{ fontSize: 11.5 }}>{s.admin.role}</span>
            </span>
          </button>
        </div>
        <div className="page">{children}</div>
      </div>

    </div>
  );
}

function Login() {
  const s = useStore();
  const [step, setStep] = useState<'form' | 'code'>('form');
  const [email, setEmail] = useState('sana.malik@bpay.pk');
  const [pw, setPw] = useState('');
  const [code, setCode] = useState('');
  const [err, setErr] = useState('');
  return (
    <div style={{ minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 24, background: 'var(--side)' }}>
      <div className="card" style={{ width: '100%', maxWidth: 420, padding: 32, gap: 18, border: 0 }}>
        <Logo sub="Admin" />
        <p className="sub" style={{ marginTop: -8 }}>Internal portal</p>
        {s.admin.expired && (
          <div className="row" style={{ background: 'var(--was)', color: 'var(--wa)', padding: '10px 12px', borderRadius: 12, fontWeight: 700, fontSize: 13 }}>
            <Icon n="clock" /> Your session expired after 15 minutes of inactivity. Sign in again.
          </div>
        )}
        {step === 'form' ? (
          <form className="col" style={{ gap: 14 }} onSubmit={(e) => { e.preventDefault(); if (!/@/.test(email) || pw.length < 4) return setErr('Enter your work email and password.'); setErr(''); setStep('code'); }}>
            <label className="fld"><span className="lb">Work email</span><input className="in" style={{ height: 46 }} value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="username" /></label>
            <label className="fld"><span className="lb">Password</span><input className="in" style={{ height: 46 }} type="password" value={pw} onChange={(e) => setPw(e.target.value)} autoComplete="current-password" /></label>
            {err && <span className="err">{err}</span>}
            <button className="btn b-pr lg" type="submit">Continue</button>
          </form>
        ) : (
          <form className="col" style={{ gap: 14 }} onSubmit={(e) => { e.preventDefault(); if (code !== '000000') return setErr('Incorrect code. Try again.'); update((d) => void (d.admin = { ...d.admin, authed: true, expired: false })); }}>
            <div><div className="b" style={{ fontSize: 16 }}>Two-factor verification</div><div className="sub">Enter the 6-digit code from your authenticator app.</div></div>
            <input className={err ? 'in bad num' : 'in num'} autoFocus style={{ height: 52, fontSize: 24, letterSpacing: '.4em', textAlign: 'center', fontWeight: 800 }} maxLength={6} value={code} onChange={(e) => { setCode(e.target.value.replace(/\D/g, '')); setErr(''); }} aria-label="Two-factor code" />
            {err && <span className="err">{err}</span>}
            <button className="btn b-pr lg" type="submit">Verify and sign in</button>
            <button className="lnk" type="button" onClick={() => setStep('form')}>Use a different account</button>
          </form>
        )}
        <p className="sub" style={{ fontSize: 12 }}>Access is logged. Only authorised BPay staff may sign in.</p>
      </div>
    </div>
  );
}
