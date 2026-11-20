'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import Icon from '@/components/Icon';
import { Logo, Pill, useUI } from '@/components/ui';
import { dateTime, rs, time } from '@/lib/format';
import { activateWithCode, bookVisit, findApp, findTerminal, recordTransaction, resubmitDocs, update, useStore } from '@/lib/store';
import { STAGES } from '@/lib/types';

export default function Status() {
  const s = useStore();
  const { toast } = useUI();
  const [isNew, setIsNew] = useState(false);
  const [lookup, setLookup] = useState('');
  const [day, setDay] = useState('');
  const [slot, setSlot] = useState('');
  const [code, setCode] = useState('');
  const [codeErr, setCodeErr] = useState('');
  const [reup, setReup] = useState<Record<string, boolean>>({});
  const [sale, setSale] = useState({ cust: 'C-100231', amt: '1180', pin: '' });

  useEffect(() => setIsNew(new URLSearchParams(window.location.search).has('new')), []);

  const a = s.myApplicationId ? findApp(s, s.myApplicationId) : undefined;

  if (!a) {
    return (
      <div className="biz">
        <Header />
        <div className="ctr" style={{ padding: '40px 20px', maxWidth: 640 }}>
          <div className="card">
            <h1 className="h2" style={{ fontSize: 26 }}>Track your application</h1>
            <p className="sub">Enter the application number from your SMS.</p>
            <div className="row">
              <input className="in" placeholder="BPM-2026-11-0873" value={lookup} onChange={(e) => setLookup(e.target.value)} />
              <button
                className="btn b-pr"
                onClick={() => (findApp(s, lookup.trim().toUpperCase()) ? update((d) => void (d.myApplicationId = lookup.trim().toUpperCase())) : toast('No application with that number'))}
              >
                Track
              </button>
            </div>
            <Link href="/business/apply" className="btn b-ou">Start a new application</Link>
          </div>
        </div>
      </div>
    );
  }

  const term = a.terminalId ? findTerminal(s, a.terminalId) : undefined;
  const merchant = a.merchantId ? s.merchants.find((m) => m.id === a.merchantId) : undefined;
  const variant = a.status === 'Rejected' ? 'rej' : a.status === 'More info' ? 'more' : null;
  const sales = merchant ? s.txns.filter((t) => t.mid === merchant.id) : [];
  const done = (i: number) => !variant && i < a.stage;
  const cur = (i: number) => (variant ? i === 1 : i === a.stage);

  return (
    <div className="biz">
      <Header />
      <div className="ctr" style={{ paddingTop: 28, paddingBottom: 120, maxWidth: 1000 }}>
        {isNew && (
          <div className="card" style={{ alignItems: 'center', textAlign: 'center', marginBottom: 20 }}>
            <div style={{ width: 80, height: 80, borderRadius: 99, background: 'var(--ok)', color: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <Icon n="check" s={44} w={2.5} />
            </div>
            <h1 className="h2">Application submitted</h1>
            <p className="sub">
              Thank you, {a.owner.split(' ')[0]}. We sent a copy to {a.phone}. Most applications are reviewed within 8 working hours.
            </p>
            <div style={{ background: 'var(--sf2)', borderRadius: 14, padding: '14px 18px' }}>
              <div className="hint">Application number</div>
              <div className="num" style={{ fontSize: 26, fontWeight: 800 }}>{a.id}</div>
            </div>
          </div>
        )}
        <div className="row sb wrap" style={{ marginBottom: 18 }}>
          <div>
            <h1 className="h2">Application status</h1>
            <p className="sub num">
              {a.id} · {a.shop} · submitted {dateTime(a.submittedAt)}
            </p>
          </div>
          <div className="row wrap">
            <button className="btn sm b-gh" onClick={() => update((d) => void (d.myApplicationId = null))}>Track another</button>
          </div>
        </div>

        <div className="row wrap" style={{ alignItems: 'flex-start', gap: 20 }}>
          <div className="card" style={{ flex: '1 1 260px', gap: 0 }}>
            {STAGES.map((n, i) => (
              <div key={n} className="row" style={{ alignItems: 'flex-start', gap: 12, padding: '8px 0' }}>
                <span className={done(i) ? 'sd ok' : cur(i) ? 'sd cur' : 'sd'}>{done(i) ? <Icon n="check" s={14} w={2.8} /> : i + 1}</span>
                <div>
                  <div style={{ fontWeight: 800 }} className={done(i) || cur(i) ? '' : 'mu'}>{n}</div>
                  <div className="hint">{done(i) ? 'Done' : cur(i) ? (variant === 'more' ? 'Action needed' : variant === 'rej' ? 'Closed' : 'In progress') : 'Pending'}</div>
                </div>
              </div>
            ))}
          </div>

          <div className="col" style={{ flex: '2 1 380px', gap: 16 }}>
            {variant === 'rej' && (
              <div className="card">
                <Pill tone="p-er">Not approved</Pill>
                <h3 style={{ fontSize: 18 }}>We&apos;re sorry, we couldn&apos;t approve this application</h3>
                <p className="sub">{a.rejectReason}</p>
                <p className="sub">You&apos;re welcome to apply again once the issue is fixed.</p>
                <div className="row wrap">
                  <button className="btn b-pr" onClick={() => toast('Calling BPay merchant support: 021 111 227 729')}><Icon n="phone" /> Contact support</button>
                  <span className="hint">021 111 227 729 · 9 AM to 9 PM</span>
                </div>
              </div>
            )}

            {variant === 'more' && a.moreInfo && (
              <div className="card" style={{ border: '2px solid var(--wa)' }}>
                <Pill tone="p-wa">More info needed</Pill>
                <h3 style={{ fontSize: 18 }}>Please re-upload {a.moreInfo.items.length} item{a.moreInfo.items.length > 1 ? 's' : ''}</h3>
                <div style={{ background: 'var(--sf2)', borderRadius: 14, padding: 14 }}>
                  <b style={{ fontSize: 13.5 }}>{a.assignee}, BPay KYC team · {time(a.moreInfo.at)}</b>
                  <p style={{ margin: '4px 0 0', fontSize: 14, lineHeight: 1.55 }}>{a.moreInfo.message}</p>
                </div>
                <div className="grid" style={{ gridTemplateColumns: 'repeat(auto-fit,minmax(200px,1fr))', gap: 12 }}>
                  {a.moreInfo.items.map((it) => (
                    <button key={it} className={reup[it] ? 'up ok' : 'up bad'} onClick={() => setReup((r) => ({ ...r, [it]: true }))}>
                      <span style={{ color: 'var(--pr)' }}><Icon n="camera" s={24} /></span>
                      <b>{it}</b>
                      {reup[it] ? <span className="pill p-ok">Uploaded</span> : <span className="hint">Tap to retake</span>}
                    </button>
                  ))}
                </div>
                <button
                  className="btn b-pr"
                  style={{ alignSelf: 'flex-start' }}
                  disabled={!a.moreInfo.items.every((i) => reup[i])}
                  onClick={() => {
                    resubmitDocs(a.id);
                    setReup({});
                    toast('Thanks! Your documents are back with the review team.');
                  }}
                >
                  Send to reviewer
                </button>
              </div>
            )}

            {!variant && a.stage === 0 && (
              <div className="card">
                <Pill tone="p-in">Submitted</Pill>
                <h3 style={{ fontSize: 18 }}>We have your application</h3>
                <p className="sub">A reviewer will pick it up shortly. We will SMS you as soon as it moves forward.</p>
              </div>
            )}

            {!variant && a.stage === 1 && (
              <div className="card">
                <Pill tone="p-wa">Under review</Pill>
                <h3 style={{ fontSize: 18 }}>{a.assignee} is checking your documents</h3>
                <p className="sub">Your identity was verified with NADRA and your bank account title matched. A reviewer is looking at your shop photos.</p>
                <div className="row wrap" style={{ gap: 8 }}>
                  <span className="pill p-ok">NADRA identity ✓</span>
                  <span className="pill p-ok">Face match {a.faceMatch}%</span>
                  <span className="pill p-ok">Account title ✓</span>
                  <span className="pill p-wa">Shop photos: in review</span>
                </div>
              </div>
            )}

            {!variant && a.stage === 2 && (
              <div className="card">
                <Pill tone="p-wa">Verification visit</Pill>
                <h3 style={{ fontSize: 18 }}>Choose a time for a short shop visit</h3>
                <p className="sub">A BPay agent will visit {a.addr} for about 15 minutes.</p>
                {a.visit ? (
                  <div className="row" style={{ background: 'var(--oks)', color: 'var(--ok)', borderRadius: 14, padding: 14, fontWeight: 800 }}>
                    <Icon n="clock" /> Booked: {a.visit}
                    <button className="lnk" style={{ marginLeft: 'auto' }} onClick={() => update((d) => void (findApp(d, a.id)!.visit = undefined))}>Change</button>
                  </div>
                ) : (
                  <>
                    <span className="lb">Day</span>
                    <div className="row wrap" style={{ gap: 8 }}>
                      {[1, 2, 4].map((n) => {
                        const d = new Date(Date.now() + n * 86400000).toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' });
                        return <button key={d} className={day === d ? 'chip on' : 'chip'} onClick={() => setDay(d)}>{d}</button>;
                      })}
                    </div>
                    <span className="lb">Time</span>
                    <div className="row wrap" style={{ gap: 8 }}>
                      {['10:00 AM – 12:00 PM', '2:00 PM – 4:00 PM', '4:00 PM – 6:00 PM'].map((t) => <button key={t} className={slot === t ? 'chip on' : 'chip'} onClick={() => setSlot(t)}>{t}</button>)}
                    </div>
                    <button className="btn b-pr" style={{ alignSelf: 'flex-start' }} disabled={!day || !slot} onClick={() => { bookVisit(a.id, `${day}, ${slot}`); toast('Visit booked. A BPay agent will call before arriving.'); }}>Confirm visit</button>
                  </>
                )}
              </div>
            )}

            {!variant && a.stage === 3 && (
              <div className="card" style={{ border: '2px solid var(--pr)' }}>
                <Pill tone="p-ok">Approved</Pill>
                <h3 style={{ fontSize: 18 }}>Congratulations, you&apos;re approved!</h3>
                <p className="sub">Merchant ID {a.merchantId}. Your terminal is being prepared. BPay Admin assigns it from warehouse stock (Terminals → Inventory &amp; dispatch).</p>
                <GettingStarted code={a.activationCode} />
              </div>
            )}

            {!variant && a.stage === 4 && term && (
              <div className="card">
                <Pill tone="p-in">Device shipped</Pill>
                <h3 style={{ fontSize: 18 }}>Terminal {term.id} is on the way</h3>
                <p className="sub num">Courier tracking {term.dispatch?.courier}</p>
                <div className="row wrap" style={{ gap: 8 }}>
                  {['Packed', 'Shipped', 'Delivered'].map((l, i) => (
                    <span key={l} className={`pill ${(term.dispatch?.stage ?? 0) >= i ? 'p-ok' : 'p-mu'}`}>
                      {l} {(term.dispatch?.stage ?? 0) >= i && '✓'}
                    </span>
                  ))}
                </div>
                <div style={{ background: 'var(--sf2)', borderRadius: 14, padding: 14 }} className="col">
                  <span className="lb">Activate your terminal</span>
                  <span className="hint">{term.dispatch?.code ? `Your activation code was sent by SMS: ${term.dispatch.code}` : 'Your activation code will arrive by SMS once BPay generates it.'}</span>
                  <div className="row">
                    <input className={codeErr ? 'in bad' : 'in'} placeholder="7K4-29Q" value={code} onChange={(e) => { setCode(e.target.value); setCodeErr(''); }} style={{ letterSpacing: '.1em', fontWeight: 800 }} />
                    <button className="btn b-pr" onClick={() => { const e = activateWithCode(a.id, code); if (e) setCodeErr(e); else toast(`${term.id} activated. You're live on BPay!`); }}>Activate</button>
                  </div>
                  {codeErr && <span className="err">{codeErr}</span>}
                </div>
              </div>
            )}

            {!variant && a.stage === 5 && merchant && (
              <div className="card" style={{ background: '#0A5A4D', color: '#fff', border: 0 }}>
                <span className="pill" style={{ alignSelf: 'flex-start', background: '#C8F25C', color: '#1F2A05' }}>Activated</span>
                <h3 style={{ fontSize: 18 }}>You&apos;re live on BPay</h3>
                <p style={{ margin: 0, opacity: 0.9 }}>Terminal {a.terminalId} is online at {a.shop}. Sales settle to your bank at 11:00 PM.</p>
                <div className="row wrap" style={{ gap: 24 }}>
                  <div><div style={{ opacity: 0.8, fontSize: 13 }}>Sales so far</div><div className="num" style={{ fontSize: 24, fontWeight: 800 }}>{rs(sales.filter((t) => t.status === 'Success').reduce((x, t) => x + t.amt, 0))}</div></div>
                  <div><div style={{ opacity: 0.8, fontSize: 13 }}>Payments</div><div className="num" style={{ fontSize: 24, fontWeight: 800 }}>{sales.length}</div></div>
                </div>
              </div>
            )}

            <div className="card">
              <h3>History</h3>
              {a.history.map((h, i) => (
                <div className="tl" key={i}>
                  <span className="tld" />
                  <div>
                    <div className="b" style={{ fontSize: 13 }}>{h.text}</div>
                    <div className="mu" style={{ fontSize: 12 }}>{dateTime(h.at)}</div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

function Header() {
  return (
    <header style={{ borderBottom: '1px solid var(--ln)', background: 'var(--sf)' }}>
      <div className="ctr row sb" style={{ minHeight: 64 }}>
        <Link href="/business" style={{ color: 'inherit', textDecoration: 'none' }}><Logo sub="for Business" /></Link>
        <Link href="/business/apply" className="lnk">New application</Link>
      </div>
    </header>
  );
}

function GettingStarted({ code }: { code?: string }) {
  return (
    <>
      <div style={{ background: 'var(--prs)', color: 'var(--prt)', borderRadius: 16, padding: 18, textAlign: 'center' }}>
        <div className="hint" style={{ color: 'var(--prt)' }}>Terminal activation code</div>
        <div className="num" style={{ fontSize: 34, fontWeight: 800, letterSpacing: '.14em' }}>{code ?? 'Sent with your device'}</div>
      </div>
      <b>Getting started</b>
      {[
        ['Switch on the terminal', 'Hold the power button for 3 seconds. Connect to Wi-Fi or use the SIM inside.'],
        ['Enter your activation code', 'The terminal links to your shop and downloads your settings.'],
        ['Make your first sale', 'Enter the amount, ask the customer to place their thumb, and hand over the receipt.'],
      ].map(([t, d], i) => (
        <div key={t} className="row" style={{ alignItems: 'flex-start', gap: 12 }}>
          <span className="sd cur">{i + 1}</span>
          <div><b>{t}</b><div className="hint">{d}</div></div>
        </div>
      ))}
    </>
  );
}
