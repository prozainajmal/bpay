'use client';

import Link from 'next/link';
import Icon from '@/components/Icon';
import { Logo } from '@/components/ui';
import { update, useStore } from '@/lib/store';

export default function Home() {
  const s = useStore();
  return (
    <div className="ctr" style={{ padding: '48px 20px', maxWidth: 980 }}>
      <div className="row sb wrap" style={{ marginBottom: 28 }}>
        <Logo />
        <button className="btn b-ou sm" onClick={() => update((d) => void (d.dark = !d.dark))}>
          <Icon n={s.dark ? 'sun' : 'moon'} s={16} /> {s.dark ? 'Light' : 'Dark'} theme
        </button>
      </div>
      <h1 className="h2">Welcome to BPay</h1>
      <p className="sub" style={{ fontSize: 15, marginTop: 8 }}>Pay with your thumb at any BPay shop. Choose where you want to go.</p>
      <div className="grid g-2" style={{ marginTop: 24 }}>
        <Link href="/business" className="card" style={{ textDecoration: 'none', color: 'inherit' }}>
          <span className="av" style={{ width: 48, height: 48, borderRadius: 14 }}>
            <Icon n="store" s={24} />
          </span>
          <h3 style={{ fontSize: 19 }}>BPay for Business</h3>
          <p className="sub">Accept thumb payments at your shop. Apply in 10 minutes and track your application.</p>
          <span className="lnk">Open <Icon n="arrow" s={16} /></span>
        </Link>
        <Link href="/admin" className="card" style={{ textDecoration: 'none', color: 'inherit' }}>
          <span className="av" style={{ width: 48, height: 48, borderRadius: 14 }}>
            <Icon n="grid" s={24} />
          </span>
          <h3 style={{ fontSize: 19 }}>BPay Admin</h3>
          <p className="sub">Staff portal for KYC review, merchants, terminals, customers, payments and risk. Authorised staff only.</p>
          <span className="lnk">Sign in <Icon n="arrow" s={16} /></span>
        </Link>
      </div>
      <h2 style={{ fontSize: 18, fontWeight: 800, margin: '32px 0 4px' }}>Mobile apps</h2>
      <p className="sub">Open on your phone or in a narrow browser window.</p>
      <div className="grid g-2" style={{ marginTop: 16 }}>
        <a href={`${base}/wallet/`} className="card" style={{ textDecoration: 'none', color: 'inherit' }}>
          <span className="av" style={{ width: 48, height: 48, borderRadius: 14 }}><Icon n="thumb" s={24} /></span>
          <h3 style={{ fontSize: 19 }}>BPay Wallet</h3>
          <p className="sub">The customer app: balance, Thumb Pay controls, send money, bills and savings.</p>
          <span className="lnk">Open <Icon n="arrow" s={16} /></span>
        </a>
        <a href={`${base}/pos/`} className="card" style={{ textDecoration: 'none', color: 'inherit' }}>
          <span className="av" style={{ width: 48, height: 48, borderRadius: 14 }}><Icon n="pos" s={24} /></span>
          <h3 style={{ fontSize: 19 }}>BPay POS</h3>
          <p className="sub">The shop terminal app: take thumb payments, cash services, refunds and daily settlement.</p>
          <span className="lnk">Open <Icon n="arrow" s={16} /></span>
        </a>
      </div>
    </div>
  );
}

const base = process.env.NEXT_PUBLIC_BASE_PATH || '';
