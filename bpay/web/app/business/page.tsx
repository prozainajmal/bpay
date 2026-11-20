'use client';

import Link from 'next/link';
import { useState } from 'react';
import Icon from '@/components/Icon';
import { Logo } from '@/components/ui';
import { useStore } from '@/lib/store';

export default function BusinessLanding() {
  const s = useStore();
  const [faq, setFaq] = useState<number | null>(null);
  const faqs = [
    ['Do my customers need a BPay account?', 'Yes. Customers open a free BPay Wallet and register their thumbs at any BPay shop, including yours.'],
    ['When do I get my money?', "Every night at 11:00 PM, today's sales minus fees are sent to your bank account via Raast."],
    ['What if the internet is slow?', 'The terminal works on 4G and Wi-Fi. A payment needs about 1 second of connection.'],
    ['Can I cancel?', 'Yes, with 30 days notice. Rented terminals are collected free of charge.'],
  ];
  const check = (t: string) => (
    <span className="row" style={{ gap: 8 }}>
      <span style={{ color: 'var(--ok)' }}>
        <Icon n="check" s={18} w={2.4} />
      </span>
      {t}
    </span>
  );
  return (
    <div className="biz">
      <header style={{ borderBottom: '1px solid var(--ln)', background: 'var(--sf)' }}>
        <div className="ctr row sb" style={{ minHeight: 68, flexWrap: 'wrap', paddingTop: 8, paddingBottom: 8 }}>
          <Link href="/" style={{ color: 'inherit', textDecoration: 'none' }}>
            <Logo sub="for Business" />
          </Link>
          <div className="row" style={{ gap: 16 }}>
            <a href="#how" className="lnk">How it works</a>
            <a href="#pricing" className="lnk">Pricing</a>
            {s.myApplicationId && <Link href="/business/status" className="lnk">My application</Link>}
            <Link href="/business/apply" className="btn sm b-pr">Apply now</Link>
          </div>
        </div>
      </header>

      <section className="ctr" style={{ paddingTop: 48, paddingBottom: 40 }}>
        <div className="row wrap" style={{ gap: 40, alignItems: 'center' }}>
          <div className="col" style={{ flex: '1 1 360px', gap: 18 }}>
            <span className="pill p-pr" style={{ alignSelf: 'flex-start' }}>For kiryana stores, pharmacies, bakeries and more</span>
            <h1 style={{ margin: 0, fontSize: 'clamp(32px,5vw,56px)', fontWeight: 800, letterSpacing: '-.03em', lineHeight: 1.04 }}>Accept thumb payments at your shop</h1>
            <p className="sub" style={{ fontSize: 17 }}>
              Customers pay with just their thumb. No cards, no QR codes, no phones. Money settles to your bank the same night, and you earn extra from cash withdrawals.
            </p>
            <div className="row wrap">
              <Link href="/business/apply" className="btn b-pr">Apply now · 10 minutes</Link>
              <a href="#how" className="btn b-ou">See how it works</a>
            </div>
            <div className="card" style={{ padding: 16, gap: 10, background: 'var(--sf2)', borderColor: 'transparent' }}>
              <span className="lb">You will need</span>
              <div className="grid" style={{ gridTemplateColumns: 'repeat(auto-fit,minmax(150px,1fr))', gap: 8, fontSize: 14 }}>
                {check('Your CNIC')}
                {check('Bank account in your name')}
                {check('3 shop photos')}
                {check('10 minutes')}
              </div>
            </div>
          </div>
          <div style={{ flex: '1 1 300px', display: 'flex', justifyContent: 'center' }}>
            <div style={{ width: 290, height: 390, borderRadius: 36, background: '#10241F', padding: 20, display: 'flex', flexDirection: 'column', gap: 14, boxShadow: '0 40px 80px rgba(10,60,50,.25)', color: '#fff' }}>
              <div className="row sb" style={{ fontSize: 12, opacity: 0.8 }}>
                <span>Al-Madina General Store</span>
                <span>T-0042</span>
              </div>
              <div style={{ background: '#0A5A4D', borderRadius: 20, padding: 18, display: 'flex', flexDirection: 'column', gap: 6 }}>
                <span style={{ fontSize: 13, opacity: 0.8 }}>Amount</span>
                <span className="num" style={{ fontSize: 34, fontWeight: 800 }}>Rs 2,350</span>
                <span className="row" style={{ gap: 6, color: '#C8F25C', fontSize: 13, fontWeight: 800 }}>
                  <Icon n="check" s={16} w={2.5} /> Paid by thumb · Ahmed R.
                </span>
              </div>
              <div style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                <div style={{ position: 'relative', width: 116, height: 116, borderRadius: 99, background: 'rgba(200,242,92,.1)', color: '#C8F25C', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <span className="rip" />
                  <span className="rip b" />
                  <Icon n="thumb" s={60} w={1.5} />
                </div>
              </div>
              <span style={{ textAlign: 'center', fontSize: 13, opacity: 0.8 }}>Place thumb on the sensor</span>
            </div>
          </div>
        </div>
      </section>

      <section className="ctr" style={{ paddingBottom: 48 }}>
        <div className="grid g-3">
          {[
            ['thumb', 'No card, no QR', 'Every adult with a CNIC can pay. Customers just place their thumb.'],
            ['bank', 'Settled tonight', "Today's sales reach your bank account by 11:00 PM via Raast."],
            ['cash', 'Extra income', 'Offer cash withdrawals and deposits. Earn Rs 20 per withdrawal.'],
            ['shield', 'No fake payments', 'Each payment is verified with NADRA in under a second.'],
          ].map(([i, t, d]) => (
            <div className="card" key={t}>
              <span style={{ color: 'var(--pr)' }}>
                <Icon n={i} s={28} />
              </span>
              <h3 style={{ fontSize: 18 }}>{t}</h3>
              <p className="sub">{d}</p>
            </div>
          ))}
        </div>
      </section>

      <section id="how" style={{ background: 'var(--sf)', borderTop: '1px solid var(--ln)', borderBottom: '1px solid var(--ln)', padding: '48px 0' }}>
        <div className="ctr col" style={{ gap: 24 }}>
          <h2 className="h2">How it works</h2>
          <div className="grid g-3">
            {[
              ['Apply', 'Fill in the form on your phone in about 10 minutes.'],
              ['Verification', 'We check your CNIC with NADRA and a BPay agent visits your shop.'],
              ['Device delivered', 'Your BPay terminal arrives by courier in 2 to 3 days.'],
              ['Start accepting', 'Enter your activation code and take your first thumb payment.'],
            ].map(([t, d], i) => (
              <div className="col" key={t} style={{ gap: 8 }}>
                <span className="sd ok">{i + 1}</span>
                <h3 style={{ margin: 0, fontSize: 18 }}>{t}</h3>
                <p className="sub">{d}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section id="pricing" className="ctr" style={{ padding: '48px 20px' }}>
        <h2 className="h2">Simple pricing</h2>
        <div className="grid g-2" style={{ marginTop: 24 }}>
          {s.plans.map((p, i) => (
            <div className="card" key={p.id} style={i === 0 ? { border: '2px solid var(--pr)' } : undefined}>
              <div className="row sb">
                <h3 style={{ fontSize: 18 }}>{p.name}</h3>
                {i === 0 && <span className="pill p-pr">Most popular</span>}
              </div>
              <div>
                <span className="num" style={{ fontSize: 34, fontWeight: 800 }}>{p.mdr.toFixed(1)}%</span>
                <span className="mu"> per thumb payment</span>
              </div>
              <div>
                <div className="kv"><span>Terminal rent</span><span>Rs {p.rent.toLocaleString('en-US')} / month</span></div>
                <div className="kv"><span>QR payments</span><span>{p.qr}%</span></div>
              </div>
              <Link href="/business/apply" className="btn b-pr">Choose {p.name}</Link>
            </div>
          ))}
        </div>
      </section>

      <section className="ctr" style={{ paddingBottom: 56, maxWidth: 860 }}>
        <h2 className="h2" style={{ marginBottom: 16 }}>Questions</h2>
        <div className="col">
          {faqs.map(([q, a], i) => (
            <div className="card" key={q} style={{ padding: 0, gap: 0 }}>
              <button className="row sb" aria-expanded={faq === i} style={{ border: 0, background: 'transparent', font: 'inherit', color: 'inherit', padding: '18px 20px', cursor: 'pointer', textAlign: 'left', fontWeight: 800 }} onClick={() => setFaq(faq === i ? null : i)}>
                {q}
                <Icon n={faq === i ? 'down' : 'right'} />
              </button>
              {faq === i && <p className="sub" style={{ padding: '0 20px 18px' }}>{a}</p>}
            </div>
          ))}
        </div>
      </section>

      <section style={{ background: '#0A5A4D', color: '#fff', padding: '48px 0' }}>
        <div className="ctr row sb wrap" style={{ gap: 20 }}>
          <div>
            <h2 className="h2">Ready in 10 minutes</h2>
            <p style={{ margin: '6px 0 0', opacity: 0.85 }}>Apply on your phone. A BPay agent visits to verify your shop.</p>
          </div>
          <Link href="/business/apply" className="btn b-ac">Apply now</Link>
        </div>
      </section>
    </div>
  );
}
