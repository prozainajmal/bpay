'use client';

import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { PointerEvent, useEffect, useRef, useState } from 'react';
import Icon from '@/components/Icon';
import { Logo, useUI } from '@/components/ui';
import { HASSAN } from '@/lib/seed';
import { getState, submitApplication, update, useStore } from '@/lib/store';
import type { Application } from '@/lib/types';
import HelpChat from '../HelpChat';

const STEPS = ['Start', 'Owner details', 'Business details', 'Settlement account', 'Plan & devices', 'Review & sign'];
const DOCS2 = [
  ['cf', 'CNIC front', 'card'],
  ['cb', 'CNIC back', 'card'],
  ['selfie', 'Selfie liveness', 'face'],
] as const;
const DOCS3 = [
  ['p1', 'Front with signboard', 'store'],
  ['p2', 'Inside the shop', 'grid'],
  ['p3', 'Counter', 'pos'],
] as const;
type UpState = 'empty' | 'uploading' | 'ok' | 'blurry';

type Form = Omit<Application, 'id' | 'submittedAt' | 'assignee' | 'status' | 'stage' | 'faceMatch' | 'history' | 'reviewNotes'>;

const EMPTY: Form = {
  phone: '', owner: '', cnic: '', issue: '', dob: '', email: '', shop: '', btype: 'Sole proprietor', cat: '', ntn: '', years: '1 to 3 years', sales: 'Rs 100,000 – 500,000',
  addr: '', city: 'Karachi', area: '', open: '9:00 AM', close: '10:00 PM', pin: { x: 52, y: 46 }, bank: 'Partner Bank', iban: '', title: '', plan: 'Standard', qty: 1, own: 'Rent', agent: true, delivery: 'Same as shop address',
};

const cnicOk = (c: string) => /^\d{5}-\d{7}-\d$/.test(c);
const ibanClean = (i: string) => i.replace(/\s/g, '').toUpperCase();
const ibanOk = (i: string) => /^PK\d{2}[A-Z]{4}\d{16}$/.test(ibanClean(i));

export default function Apply() {
  const s = useStore();
  const router = useRouter();
  const { toast } = useUI();
  const draft = s.draft as (Partial<Form> & { _step?: number; _verified?: boolean; _ups?: Record<string, UpState>; _iban?: string }) | null;
  const [f, setF] = useState<Form>({ ...EMPTY, ...(draft ?? {}) } as Form);
  const [step, setStep] = useState(draft?._step ?? 1);
  const [verified, setVerified] = useState(!!draft?._verified);
  const [otpSent, setOtpSent] = useState(!!draft?._verified);
  const [otp, setOtp] = useState('');
  const [otpErr, setOtpErr] = useState('');
  const [ups, setUps] = useState<Record<string, UpState>>(draft?._ups ?? {});
  const [prog, setProg] = useState<Record<string, number>>({});
  const [tries, setTries] = useState<Record<string, number>>({});
  const [ibanState, setIbanState] = useState<string>(draft?._iban ?? '');
  const [tried, setTried] = useState<Record<number, boolean>>({});
  const [consent, setConsent] = useState<Record<string, boolean>>({});
  const [signed, setSigned] = useState(false);
  const [saved, setSaved] = useState(draft ? 'Draft restored' : 'Not saved yet');
  const sig = useRef<HTMLCanvasElement>(null);
  const map = useRef<HTMLDivElement>(null);
  const drag = useRef(false);
  const drawing = useRef(false);
  const taps = useRef(0);

  // Auto-save the draft to local storage.
  useEffect(() => {
    const t = setTimeout(() => {
      update((d) => void (d.draft = { ...f, _step: step, _verified: verified, _ups: ups, _iban: ibanState } as State['draft']));
      setSaved('Saved just now');
    }, 500);
    return () => clearTimeout(t);
  }, [f, step, verified, ups, ibanState]);

  const set = <K extends keyof Form>(k: K, v: Form[K]) => setF((x) => ({ ...x, [k]: v }));

  const upload = (k: string) => {
    if (ups[k] === 'uploading') return;
    setUps((u) => ({ ...u, [k]: 'uploading' }));
    let p = 0;
    const iv = setInterval(() => {
      p += 14;
      setProg((x) => ({ ...x, [k]: Math.min(100, p) }));
      if (p >= 100) {
        clearInterval(iv);
        // The first try of CNIC back and shop front comes back blurry, to show the error state.
        const blurry = (k === 'cb' || k === 'p1') && !(tries[k] > 0);
        setTries((t) => ({ ...t, [k]: (t[k] ?? 0) + 1 }));
        setUps((u) => ({ ...u, [k]: blurry ? 'blurry' : 'ok' }));
      }
    }, 110);
  };

  const ok = (n: number) => {
    if (n === 1) return verified;
    if (n === 2) return f.owner.trim().length > 2 && cnicOk(f.cnic) && !!f.issue && !!f.dob && ['cf', 'cb', 'selfie'].every((k) => ups[k] === 'ok');
    if (n === 3) return !!f.shop.trim() && !!f.cat && !!f.addr.trim() && !!f.area.trim() && ['p1', 'p2', 'p3'].every((k) => ups[k] === 'ok');
    if (n === 4) return ibanState === 'ok';
    if (n === 6) return !!(consent.a && consent.b && consent.c && signed);
    return true;
  };

  const next = () => {
    if (!ok(step)) {
      setTried((t) => ({ ...t, [step]: true }));
      toast('Please fix the highlighted items');
      return;
    }
    setStep(step + 1);
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  const autofill = () => {
    setF({ ...EMPTY, ...HASSAN } as Form);
    setVerified(true);
    setOtpSent(true);
    setUps({ cf: 'ok', cb: 'ok', selfie: 'ok', p1: 'ok', p2: 'ok', p3: 'ok' });
    setIbanState('ok');
    toast('Saved details restored');
  };

  const verifyIban = () => {
    if (!ibanOk(f.iban)) return toast('Enter a valid 24-character IBAN first');
    setIbanState('checking');
    setTimeout(() => {
      const mismatch = ibanClean(f.iban).endsWith('0000');
      setIbanState(mismatch ? 'mismatch' : 'ok');
      set('title', mismatch ? 'ALI TRADERS' : f.owner.toUpperCase());
    }, 1200);
  };

  const movePin = (e: PointerEvent) => {
    const r = map.current!.getBoundingClientRect();
    set('pin', { x: Math.round(Math.max(4, Math.min(96, ((e.clientX - r.left) / r.width) * 100))), y: Math.round(Math.max(12, Math.min(96, ((e.clientY - r.top) / r.height) * 100))) });
  };

  const sigPoint = (e: PointerEvent<HTMLCanvasElement>) => {
    const c = sig.current!;
    const r = c.getBoundingClientRect();
    return [((e.clientX - r.left) * c.width) / r.width, ((e.clientY - r.top) * c.height) / r.height] as const;
  };

  const submit = () => {
    if (!ok(6)) return toast('Tick all three boxes and sign');
    const id = submitApplication({ ...f, title: f.title || f.owner.toUpperCase() });
    toast(`Application ${id} submitted`);
    router.push('/business/status?new=1');
  };

  const plan = s.plans.find((p) => p.name === f.plan) ?? s.plans[0];
  const monthly = f.own === 'Rent' ? plan.rent * f.qty : 0;
  const t = !!tried[step];
  const er = {
    owner: t && f.owner.trim().length < 3,
    cnic: (t || f.cnic.length > 14) && !cnicOk(f.cnic),
    issue: t && !f.issue,
    dob: t && !f.dob,
    shop: t && !f.shop.trim(),
    cat: t && !f.cat,
    addr: t && (!f.addr.trim() || !f.area.trim()),
  };

  const upTile = (k: string, label: string, icon: string) => {
    const st = ups[k] ?? 'empty';
    const pr = prog[k] ?? 0;
    return (
      <button key={k} className={`up ${st === 'ok' ? 'ok' : st === 'blurry' ? 'bad' : st === 'uploading' ? 'ing' : ''}`} onClick={() => upload(k)}>
        {st === 'empty' && (
          <>
            <span style={{ color: 'var(--pr)' }}><Icon n={icon} s={26} /></span>
            <b>{label}</b>
            <span className="hint">{k === 'selfie' ? 'Tap to start the camera' : 'Tap to take a photo'}</span>
          </>
        )}
        {st === 'uploading' && (
          <>
            <b>{label}</b>
            <span className="hint">{k === 'selfie' ? (pr < 50 ? 'Blink slowly…' : 'Turn your head left…') : `Uploading ${pr}%`}</span>
            <div className="prog"><div style={{ width: `${pr}%` }} /></div>
          </>
        )}
        {st === 'ok' && (
          <>
            <div style={{ width: '100%', height: 64, borderRadius: 10, background: '#2A5C51', color: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon n={icon} s={28} /></div>
            <b className="row" style={{ gap: 6 }}>{label}<span style={{ color: 'var(--ok)' }}><Icon n="check" s={16} w={2.6} /></span></b>
            <span className="hint">{k === 'selfie' ? 'Liveness confirmed' : 'Clear and readable'}</span>
          </>
        )}
        {st === 'blurry' && (
          <>
            <span style={{ color: 'var(--er)' }}><Icon n="alert" s={24} /></span>
            <b>{label}</b>
            <span className="err">Image is blurry, retake</span>
            <span className="hint">Tap to retake</span>
          </>
        )}
      </button>
    );
  };

  return (
    <div className="biz">
      <header style={{ borderBottom: '1px solid var(--ln)', background: 'var(--sf)', position: 'sticky', top: 0, zIndex: 20 }}>
        <div className="ctr row sb wrap" style={{ minHeight: 64, gap: 8, paddingTop: 8, paddingBottom: 8 }}>
          <Link href="/business" style={{ color: 'inherit', textDecoration: 'none' }}><Logo sub="for Business" /></Link>
          <div className="row wrap">
            <span className="hint row" style={{ gap: 6 }}><Icon n="check" s={14} />{saved}</span>
            <button className="btn sm b-ou" onClick={() => { toast(`Saved. Come back to this page any time to continue.`); router.push('/business'); }}>Save &amp; continue later</button>
          </div>
        </div>
      </header>

      <div className="ctr" style={{ paddingTop: 24, paddingBottom: 120, maxWidth: 860 }}>
        <div className="col" style={{ gap: 10, marginBottom: 18 }}>
          <div className="row sb wrap">
            {/* Tapping the step label 5 times fills in saved details (support shortcut). */}
            <span className="lb" onClick={() => { taps.current += 1; if (taps.current >= 5) { taps.current = 0; autofill(); } }}>Step {step} of 6 · {STEPS[step - 1]}</span>
          </div>
          <div className="prog" style={{ height: 8 }}><div style={{ width: `${((step - 1) / 6) * 100 + 8}%` }} /></div>
          <div className="row wrap" style={{ gap: 6 }}>
            {STEPS.map((l, i) => {
              const n = i + 1;
              const done = n < step && ok(n);
              return (
                <button key={l} className="row" style={{ border: 0, background: 'none', font: 'inherit', color: 'inherit', cursor: 'pointer', gap: 6, padding: '4px 6px 4px 0' }} onClick={() => (n <= step || ok(n - 1)) && setStep(n)}>
                  <span className={n === step ? 'sd cur' : done ? 'sd ok' : 'sd'} style={{ width: 24, height: 24, fontSize: 11.5 }}>{done ? '✓' : n}</span>
                  <span style={{ fontSize: 12.5, fontWeight: 700 }} className={n === step ? '' : 'mu'}>{l}</span>
                </button>
              );
            })}
          </div>
        </div>

        {step === 1 && (
          <div className="card">
            <h2 className="h2" style={{ fontSize: 26 }}>Let&apos;s start with your mobile number</h2>
            <p className="sub">We&apos;ll text you a code. This number becomes your merchant login.</p>
            <label className="fld">
              <span className="lb">Owner mobile number</span>
              <input className="in" inputMode="tel" value={f.phone} onChange={(e) => set('phone', e.target.value)} placeholder="+92 312 3456789" />
            </label>
            {otpSent ? (
              <>
                <label className="fld">
                  <span className="lb">6-digit code</span>
                  <input className={otpErr ? 'in bad' : 'in'} inputMode="numeric" maxLength={6} value={otp} onChange={(e) => { setOtp(e.target.value.replace(/\D/g, '')); setOtpErr(''); }} style={{ fontSize: 22, letterSpacing: '.4em', fontWeight: 800, textAlign: 'center' }} aria-label="OTP" />
                  <span className="hint">Didn&apos;t get it? <button className="lnk" style={{ fontSize: 12.5 }} onClick={() => toast(`Code re-sent to ${f.phone}`)}>Resend</button></span>
                  {otpErr && <span className="err">{otpErr}</span>}
                </label>
                <button className="btn b-pr" onClick={() => (otp === '000000' || verified ? (setVerified(true), setStep(2)) : setOtpErr('That code is not right. Try again.'))}>Verify and continue</button>
              </>
            ) : (
              <button className="btn b-pr" onClick={() => (f.phone.replace(/\D/g, '').length < 10 ? toast('Enter a valid mobile number') : (setOtpSent(true), toast(`Code sent to ${f.phone}`)))}>Send code</button>
            )}
          </div>
        )}

        {step === 2 && (
          <div className="card">
            <h2 className="h2" style={{ fontSize: 26 }}>Owner details</h2>
            <p className="sub">Exactly as on your CNIC. We verify them with NADRA.</p>
            <div className="grid g-2">
              <label className="fld"><span className="lb">Full name</span><input className={er.owner ? 'in bad' : 'in'} value={f.owner} onChange={(e) => set('owner', e.target.value)} />{er.owner && <span className="err">Enter your full name</span>}</label>
              <label className="fld"><span className="lb">CNIC number</span><input className={er.cnic ? 'in bad' : cnicOk(f.cnic) ? 'in good' : 'in'} value={f.cnic} onChange={(e) => set('cnic', e.target.value)} placeholder="42201-1234567-1" />{er.cnic && <span className="err">Use the format 12345-1234567-1</span>}</label>
              <label className="fld"><span className="lb">CNIC issue date</span><input className={er.issue ? 'in bad' : 'in'} value={f.issue} onChange={(e) => set('issue', e.target.value)} placeholder="DD/MM/YYYY" /></label>
              <label className="fld"><span className="lb">Date of birth</span><input className={er.dob ? 'in bad' : 'in'} value={f.dob} onChange={(e) => set('dob', e.target.value)} placeholder="DD/MM/YYYY" /></label>
              <label className="fld"><span className="lb">Email <span className="mu" style={{ fontWeight: 600 }}>(optional)</span></span><input className="in" value={f.email} onChange={(e) => set('email', e.target.value)} placeholder="name@example.com" /></label>
            </div>
            <span className="lb">CNIC photos and selfie</span>
            <div className="grid" style={{ gridTemplateColumns: 'repeat(auto-fit,minmax(180px,1fr))', gap: 12 }}>{DOCS2.map(([k, l, i]) => upTile(k, l, i))}</div>
            {t && !['cf', 'cb', 'selfie'].every((k) => ups[k] === 'ok') && <span className="err">Upload both sides of your CNIC and complete the selfie check</span>}
          </div>
        )}

        {step === 3 && (
          <div className="card">
            <h2 className="h2" style={{ fontSize: 26 }}>Business details</h2>
            <div className="grid g-2">
              <label className="fld"><span className="lb">Shop name</span><input className={er.shop ? 'in bad' : 'in'} value={f.shop} onChange={(e) => set('shop', e.target.value)} />{er.shop && <span className="err">Enter the name on your signboard</span>}</label>
              <label className="fld"><span className="lb">NTN <span className="mu" style={{ fontWeight: 600 }}>(optional)</span></span><input className="in" value={f.ntn} onChange={(e) => set('ntn', e.target.value)} placeholder="1234567-8" /></label>
            </div>
            <span className="lb">Business type</span>
            <div className="row wrap">{['Sole proprietor', 'Partnership', 'Company'].map((b) => <button key={b} className={f.btype === b ? 'radio on' : 'radio'} onClick={() => set('btype', b)}><span className="rd" />{b}</button>)}</div>
            <span className="lb">Category</span>
            <div className="row wrap" style={{ gap: 8 }}>{['Kiryana', 'Pharmacy', 'Bakery', 'Restaurant', 'Mobile shop', 'Clothing', 'Other'].map((c) => <button key={c} className={f.cat === c ? 'chip on' : 'chip'} onClick={() => set('cat', c)}>{c}</button>)}</div>
            {er.cat && <span className="err">Choose a category</span>}
            <div className="grid g-2">
              <label className="fld"><span className="lb">Years in business</span><select className="in" value={f.years} onChange={(e) => set('years', e.target.value)}>{['Less than 1 year', '1 to 3 years', '3 to 5 years', '5 to 10 years', 'More than 10 years'].map((o) => <option key={o}>{o}</option>)}</select></label>
              <label className="fld"><span className="lb">Expected monthly sales</span><select className="in" value={f.sales} onChange={(e) => set('sales', e.target.value)}>{['Under Rs 100,000', 'Rs 100,000 – 500,000', 'Rs 500,000 – 1,500,000', 'Rs 1,500,000 – 5,000,000', 'Above Rs 5,000,000'].map((o) => <option key={o}>{o}</option>)}</select></label>
              <label className="fld"><span className="lb">City</span><select className="in" value={f.city} onChange={(e) => set('city', e.target.value)}>{['Karachi', 'Lahore', 'Islamabad', 'Rawalpindi', 'Faisalabad', 'Peshawar', 'Multan', 'Quetta', 'Hyderabad', 'Sialkot'].map((o) => <option key={o}>{o}</option>)}</select></label>
              <label className="fld"><span className="lb">Area</span><input className={er.addr && !f.area.trim() ? 'in bad' : 'in'} value={f.area} onChange={(e) => set('area', e.target.value)} placeholder="Tariq Road" /></label>
            </div>
            <label className="fld"><span className="lb">Shop address</span><input className={er.addr && !f.addr.trim() ? 'in bad' : 'in'} value={f.addr} onChange={(e) => set('addr', e.target.value)} placeholder="Shop number, street, area, city" />{er.addr && <span className="err">Enter your shop address and area</span>}</label>
            <div className="col" style={{ gap: 6 }}>
              <span className="lb">Drag the pin to your shop&apos;s exact spot</span>
              <div
                ref={map}
                onPointerDown={(e) => { drag.current = true; (e.currentTarget as HTMLDivElement).setPointerCapture(e.pointerId); movePin(e); }}
                onPointerMove={(e) => drag.current && movePin(e)}
                onPointerUp={() => (drag.current = false)}
                style={{ position: 'relative', height: 220, borderRadius: 16, background: 'var(--sf2)', overflow: 'hidden', touchAction: 'none', cursor: 'grab' }}
              >
                <span style={{ position: 'absolute', left: 0, right: 0, top: '38%', height: 16, background: 'var(--sf)' }} />
                <span style={{ position: 'absolute', top: 0, bottom: 0, left: '30%', width: 14, background: 'var(--sf)' }} />
                <span style={{ position: 'absolute', top: 0, bottom: 0, left: '72%', width: 10, background: 'var(--sf)' }} />
                <span style={{ position: 'absolute', left: 0, right: 0, top: '78%', height: 10, background: 'var(--sf)' }} />
                <span style={{ position: 'absolute', left: 8, top: 8, background: 'var(--sf)', borderRadius: 8, padding: '4px 8px', fontSize: 12, fontWeight: 700 }}>{f.area || 'Your area'}, {f.city}</span>
                <span style={{ position: 'absolute', left: `${f.pin.x}%`, top: `${f.pin.y}%`, width: 34, height: 34, margin: '-34px 0 0 -17px', borderRadius: '99px 99px 99px 0', transform: 'rotate(-45deg)', background: 'var(--pr)', border: '3px solid var(--sf)', boxShadow: '0 6px 14px rgba(0,0,0,.25)' }} />
              </div>
              <span className="hint num">Pin at {(24.873 + (50 - f.pin.y) * 0.0004).toFixed(4)}° N, {(67.064 + (f.pin.x - 50) * 0.0004).toFixed(4)}° E</span>
            </div>
            <div className="grid g-2">
              {(['open', 'close'] as const).map((k) => (
                <label className="fld" key={k}><span className="lb">{k === 'open' ? 'Opens at' : 'Closes at'}</span><select className="in" value={f[k]} onChange={(e) => set(k, e.target.value)}>{['7:00 AM', '8:00 AM', '9:00 AM', '10:00 AM', '11:00 AM', '8:00 PM', '9:00 PM', '10:00 PM', '11:00 PM', 'Midnight', 'Open 24 hours'].map((o) => <option key={o}>{o}</option>)}</select></label>
              ))}
            </div>
            <span className="lb">Shop photos</span>
            <div className="grid" style={{ gridTemplateColumns: 'repeat(auto-fit,minmax(180px,1fr))', gap: 12 }}>{DOCS3.map(([k, l, i]) => upTile(k, l, i))}</div>
            {t && !['p1', 'p2', 'p3'].every((k) => ups[k] === 'ok') && <span className="err">Upload all three shop photos</span>}
          </div>
        )}

        {step === 4 && (
          <div className="card">
            <h2 className="h2" style={{ fontSize: 26 }}>Settlement account</h2>
            <p className="sub">Your daily sales are paid here every night. The account must be in the owner&apos;s name.</p>
            <label className="fld"><span className="lb">Bank</span><select className="in" value={f.bank} onChange={(e) => set('bank', e.target.value)}>{['Partner Bank', 'National Commercial Bank', 'City Islamic Bank', 'Metro Savings Bank', 'Frontier Microfinance Bank'].map((o) => <option key={o}>{o}</option>)}</select></label>
            <label className="fld">
              <span className="lb">IBAN</span>
              <input className={(f.iban.length > 6 && !ibanOk(f.iban)) || ibanState === 'mismatch' ? 'in bad' : ibanState === 'ok' ? 'in good' : 'in'} value={f.iban} onChange={(e) => { set('iban', e.target.value); setIbanState(''); }} placeholder="PK62 PBNK 0000 4412 3398 1873" style={{ letterSpacing: '.04em' }} />
              {f.iban.length > 6 && !ibanOk(f.iban) && <span className="err">IBAN starts with PK, then 2 digits, a 4-letter bank code and 16 digits</span>}
                          </label>
            {(ibanState === '' || ibanState === 'checking') && <button className="btn b-pr" style={{ alignSelf: 'flex-start' }} disabled={ibanState === 'checking'} onClick={verifyIban}>{ibanState === 'checking' ? 'Checking with your bank…' : 'Verify account'}</button>}
            {ibanState === 'ok' && (
              <div className="row wrap" style={{ background: 'var(--oks)', borderRadius: 14, padding: 14, gap: 12 }}>
                <span style={{ color: 'var(--ok)' }}><Icon n="check" s={24} w={2.4} /></span>
                <div style={{ flex: 1 }}><div className="hint">Account title</div><div style={{ fontWeight: 800, fontSize: 17 }}>{f.title || f.owner.toUpperCase()}</div></div>
                <span className="pill p-ok">Matches owner name</span>
              </div>
            )}
            {ibanState === 'mismatch' && (
              <div className="row" style={{ background: 'var(--ers)', borderRadius: 14, padding: 14, gap: 12, color: 'var(--er)' }}>
                <Icon n="alert" s={24} />
                <div><div style={{ fontWeight: 800 }}>Account title does not match</div><div style={{ fontSize: 13.5, color: 'var(--tx)' }}>This account belongs to ALI TRADERS, not {f.owner.toUpperCase() || 'the owner'}. Use an account in your own name.</div></div>
              </div>
            )}
          </div>
        )}

        {step === 5 && (
          <div className="card">
            <h2 className="h2" style={{ fontSize: 26 }}>Plan and devices</h2>
            <div className="row wrap">{s.plans.map((p) => <button key={p.id} className={f.plan === p.name ? 'radio on' : 'radio'} onClick={() => set('plan', p.name)}><span className="rd" /><span><span style={{ display: 'block', fontSize: 16 }}>{p.name}</span><span className="hint" style={{ fontWeight: 600 }}>{p.mdr}% per thumb payment · Rs {p.rent.toLocaleString('en-US')} / month rent</span></span></button>)}</div>
            <div className="row sb wrap">
              <span className="lb">Number of terminals</span>
              <div className="row" style={{ background: 'var(--sf2)', borderRadius: 14, padding: 4, gap: 4 }}>
                <button className="btn sm b-ou" style={{ width: 40, padding: 0 }} aria-label="Fewer terminals" onClick={() => set('qty', Math.max(1, f.qty - 1))}>−</button>
                <span className="num" style={{ width: 40, textAlign: 'center', fontWeight: 800, fontSize: 18 }}>{f.qty}</span>
                <button className="btn sm b-ou" style={{ width: 40, padding: 0 }} aria-label="More terminals" onClick={() => set('qty', Math.min(5, f.qty + 1))}>+</button>
              </div>
            </div>
            <div className="seg" style={{ alignSelf: 'flex-start' }}>{(['Rent', 'Buy'] as const).map((o) => <button key={o} className={f.own === o ? 'sg on' : 'sg'} onClick={() => set('own', o)}>{o === 'Rent' ? 'Rent monthly' : 'Buy (Rs 38,000 each)'}</button>)}</div>
            <div className="row" style={{ background: 'var(--sf2)', borderRadius: 14, padding: 14, gap: 14 }}>
              <span style={{ color: 'var(--pr)' }}><Icon n="cash" s={26} /></span>
              <div style={{ flex: 1 }}><div style={{ fontWeight: 800 }}>Agent services</div><div className="hint">Let BPay customers withdraw and deposit cash at your shop. Earn Rs {s.agentCommission.withdrawal} per withdrawal and Rs {s.agentCommission.deposit} per deposit.</div></div>
              <button className={f.agent ? 'tg on' : 'tg'} role="switch" aria-checked={f.agent} aria-label="Agent services" onClick={() => set('agent', !f.agent)}><span /></button>
            </div>
            <span className="lb">Delivery address</span>
            <div className="row wrap">{['Same as shop address', 'Other address'].map((d) => <button key={d} className={(f.delivery === 'Same as shop address') === (d === 'Same as shop address') ? 'radio on' : 'radio'} onClick={() => set('delivery', d === 'Other address' ? '' : d)}><span className="rd" />{d}</button>)}</div>
            {f.delivery !== 'Same as shop address' && <input className="in" value={f.delivery} onChange={(e) => set('delivery', e.target.value)} placeholder="Delivery address" />}
            <div style={{ background: 'var(--prs)', borderRadius: 16, padding: 16, color: 'var(--prt)' }}>
              <div className="row sb" style={{ marginBottom: 6 }}><b>Monthly cost summary</b><b className="num" style={{ fontSize: 18 }}>{f.own === 'Rent' ? `Rs ${monthly.toLocaleString('en-US')} per month` : `Rs ${(38000 * f.qty).toLocaleString('en-US')} once`}</b></div>
              <div className="kv"><span>Terminal rent</span><span>{f.own === 'Rent' ? `Rs ${monthly.toLocaleString('en-US')} / month` : 'None'}</span></div>
              <div className="kv"><span>Terminal purchase</span><span>{f.own === 'Buy' ? `Rs ${(38000 * f.qty).toLocaleString('en-US')} one-time` : 'None'}</span></div>
              <div className="kv"><span>Thumb Pay fee</span><span>{plan.mdr}% of each payment</span></div>
              <div className="kv"><span>Agent income</span><span>{f.agent ? `+ Rs ${s.agentCommission.withdrawal} per withdrawal` : 'Off'}</span></div>
              <div className="kv"><span>Delivery</span><span>Free</span></div>
            </div>
          </div>
        )}

        {step === 6 && (
          <div className="col" style={{ gap: 14 }}>
            <h2 className="h2" style={{ fontSize: 26 }}>Review and sign</h2>
            <div className="grid g-2">
              {[
                ['Owner', 2, [['Name', f.owner], ['CNIC', f.cnic], ['Mobile', f.phone], ['Documents', 'CNIC and selfie verified']]],
                ['Business', 3, [['Shop', f.shop], ['Type', `${f.btype} · ${f.cat}`], ['Address', f.addr], ['Hours', `${f.open} to ${f.close}`]]],
                ['Settlement', 4, [['Bank', f.bank], ['IBAN', `${ibanClean(f.iban).slice(0, 4)} •••• •••• •••• ${ibanClean(f.iban).slice(-4)}`], ['Account title', `${f.title || f.owner.toUpperCase()} ✓`]]],
                ['Plan and devices', 5, [['Plan', f.plan], ['Terminals', `${f.qty} · ${f.own}`], ['Agent services', f.agent ? 'On' : 'Off'], ['Delivery', f.delivery || '—']]],
              ].map(([title, n, rows]) => (
                <div className="card" key={title as string} style={{ gap: 6 }}>
                  <div className="row sb"><h3>{title as string}</h3><button className="lnk" onClick={() => setStep(n as number)}>Edit</button></div>
                  <div>{(rows as string[][]).map(([k, v]) => <div className="kv" key={k}><span>{k}</span><span>{v || '—'}</span></div>)}</div>
                </div>
              ))}
            </div>
            <div className="card">
              <h3>BPay Merchant Agreement</h3>
              <div tabIndex={0} style={{ height: 170, overflowY: 'auto', border: '1px solid var(--ln)', borderRadius: 12, padding: 14, fontSize: 13.5, lineHeight: 1.6, color: 'var(--mu)' }}>
                1. BPay provides the merchant with a payment terminal and access to Thumb Pay, QR and agent services. 2. The merchant will accept payments only for genuine sales. 3. Fees are deducted from each settlement as per the chosen plan. 4. Settlements are made every night to the verified account. 5. The merchant will keep the terminal safe and report loss or damage within 24 hours. 6. Rented terminals remain BPay property and are collected free on cancellation. 7. BPay may suspend the account if fraud is suspected, with notice where the law allows. 8. Either party may end this agreement with 30 days written notice. 9. Customer data seen on the terminal must not be copied or shared. 10. This agreement is governed by the laws of Pakistan.
              </div>
              {[
                ['a', 'I confirm the information is true and the bank account is in my name.'],
                ['b', 'I agree to the BPay Merchant Agreement and fee schedule.'],
                ['c', 'I allow BPay to verify my identity with NADRA and visit my shop.'],
              ].map(([k, l]) => (
                <button key={k} className="row" role="checkbox" aria-checked={!!consent[k]} style={{ border: 0, background: 'none', font: 'inherit', color: 'inherit', cursor: 'pointer', textAlign: 'left', alignItems: 'flex-start', padding: '4px 0' }} onClick={() => setConsent((c) => ({ ...c, [k]: !c[k] }))}>
                  <span className={consent[k] ? 'box on' : 'box'}>{consent[k] && <Icon n="check" s={14} w={3} />}</span>
                  <span style={{ fontSize: 14, lineHeight: 1.5 }}>{l}</span>
                </button>
              ))}
            </div>
            <div className="card">
              <div className="row sb"><h3>Your signature</h3><button className="lnk" style={{ fontSize: 13, color: 'var(--mu)' }} onClick={() => { const c = sig.current!; c.getContext('2d')!.clearRect(0, 0, c.width, c.height); setSigned(false); }}>Clear</button></div>
              <canvas
                ref={sig}
                width={600}
                height={170}
                aria-label="Signature pad"
                onPointerDown={(e) => {
                  const ctx = sig.current!.getContext('2d')!;
                  e.currentTarget.setPointerCapture(e.pointerId);
                  ctx.lineWidth = 2.6;
                  ctx.lineCap = 'round';
                  ctx.strokeStyle = getComputedStyle(sig.current!).color;
                  const [x, y] = sigPoint(e);
                  ctx.beginPath();
                  ctx.moveTo(x, y);
                  drawing.current = true;
                }}
                onPointerMove={(e) => {
                  if (!drawing.current) return;
                  const ctx = sig.current!.getContext('2d')!;
                  const [x, y] = sigPoint(e);
                  ctx.lineTo(x, y);
                  ctx.stroke();
                  if (!signed) setSigned(true);
                }}
                onPointerUp={() => (drawing.current = false)}
                style={{ width: '100%', height: 170, border: '1.5px dashed var(--ln)', borderRadius: 14, background: 'var(--sf2)', color: 'var(--tx)', touchAction: 'none', cursor: 'crosshair' }}
              />
              <span className="hint">Sign with your finger or mouse. {signed ? 'Signed.' : 'Not signed yet.'}</span>
            </div>
            <button className="btn b-pr" disabled={!ok(6)} onClick={submit}>Submit application</button>
          </div>
        )}

        <div className="row sb" style={{ marginTop: 18 }}>
          {step > 1 ? <button className="btn b-ou" onClick={() => setStep(step - 1)}>Back</button> : <span />}
          {step > 1 && step < 6 && <button className="btn b-pr" onClick={next}>Continue</button>}
        </div>
      </div>
      <HelpChat step={STEPS[step - 1]} />
    </div>
  );
}

type State = ReturnType<typeof getState>;
