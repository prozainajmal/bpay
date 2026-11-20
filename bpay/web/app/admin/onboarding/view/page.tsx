'use client';

import Link from 'next/link';
import { useSearchParams, useRouter } from 'next/navigation';
import { Suspense, useEffect, useState } from 'react';
import Icon from '@/components/Icon';
import { Empty, KV, Pill, useUI } from '@/components/ui';
import { dateTime } from '@/lib/format';
import { approveApplication, findApp, rejectApplication, requestMoreInfo, requestVisit, startReview, update, useStore } from '@/lib/store';

const DOCS = ['CNIC front', 'CNIC back', 'Selfie', 'Shop front', 'Inside shop', 'Counter'];
const CHECKLIST = ['Shop signboard matches the business name', 'Shop photos show a real, operating shop', 'Address on map matches the area given', 'Owner selfie is the same person as CNIC'];

export default function Page() {
  return (
    <Suspense>
      <Review />
    </Suspense>
  );
}

function Review() {
  const id = useSearchParams().get('id') ?? '';
  const s = useStore();
  const router = useRouter();
  const { confirm, toast } = useUI();
  const [doc, setDoc] = useState(0);
  const [zoom, setZoom] = useState(1);
  const [rot, setRot] = useState(0);
  const [manual, setManual] = useState<null | boolean>(null);
  const [checks, setChecks] = useState<boolean[]>([false, false, false, false]);
  const [comment, setComment] = useState('');
  const a = findApp(s, decodeURIComponent(id));

  useEffect(() => {
    if (a?.status === 'Submitted') startReview(a.id);
  }, [a?.id, a?.status]);

  if (!a) return <Empty title="Application not found"><Link href="/admin/onboarding" className="lnk">Back to queue</Link></Empty>;
  const open = a.status === 'Submitted' || a.status === 'In review' || a.status === 'More info';
  const duplicate = s.merchants.some((m) => m.name === a.shop && m.appId !== a.id);
  const ibanMatch = a.title.toUpperCase() === a.owner.toUpperCase();
  const canApprove = checks.every(Boolean) && manual === true && ibanMatch && open;
  const autoChecks = [
    ['NADRA identity check', `Name, CNIC ${a.cnic.slice(0, 5)}-•••••••-${a.cnic.slice(-1)} and photo match`, true],
    ['Face match', `Selfie vs NADRA photo: ${a.faceMatch}%`, a.faceMatch >= 85],
    ['Sanctions screening', 'No matches on 4 lists', true],
    ['IBAN title match', `Account title ${a.title} ${ibanMatch ? 'matches' : 'does not match'} owner`, ibanMatch],
    ['Duplicate check', duplicate ? 'Another merchant uses this shop name' : 'No other merchant with this CNIC, IBAN or device', !duplicate],
  ] as const;

  return (
    <>
      <Link href="/admin/onboarding" className="lnk"><Icon n="left" s={16} /> Review queue</Link>
      <div className="row sb wrap">
        <div>
          <h1 className="h1">{a.shop}</h1>
          <div className="row wrap" style={{ gap: 8, marginTop: 4 }}>
            <Pill>{a.status}</Pill>
            <span className="mu" style={{ fontSize: 13 }}>{a.id} · {a.owner} · {a.addr} · {a.cat} · submitted {dateTime(a.submittedAt)}</span>
          </div>
        </div>
        <label className="row" style={{ gap: 8 }}>
          <span className="lb">Assignee</span>
          <select className="in" style={{ width: 170 }} value={a.assignee} onChange={(e) => update((d) => void (findApp(d, a.id)!.assignee = e.target.value))}>
            {['Unassigned', 'Sana Malik', 'Hira Shah', 'Omar Farooq'].map((x) => <option key={x}>{x}</option>)}
          </select>
        </label>
      </div>

      <div className="row wrap" style={{ alignItems: 'flex-start', gap: 16 }}>
        <div className="card" style={{ flex: '1 1 440px' }}>
          <div className="row sb wrap">
            <div className="row wrap" style={{ gap: 6 }}>{DOCS.map((d, i) => <button key={d} className={doc === i ? 'chip on' : 'chip'} onClick={() => { setDoc(i); setZoom(1); setRot(0); }}>{d}</button>)}</div>
            <div className="row" style={{ gap: 4 }}>
              <button className="ib" aria-label="Zoom out" onClick={() => setZoom(Math.max(0.6, zoom - 0.3))}><Icon n="minus" /></button>
              <button className="ib" aria-label="Zoom in" onClick={() => setZoom(Math.min(2.2, zoom + 0.3))}><Icon n="plus" /></button>
              <button className="ib" aria-label="Rotate" onClick={() => setRot((rot + 90) % 360)}><Icon n="refresh" /></button>
            </div>
          </div>
          <div className="doc" style={{ height: 380 }}>
            <div style={{ transform: `scale(${zoom}) rotate(${rot}deg)`, transition: 'transform .25s' }}>
              {doc < 2 && (
                <div style={{ width: 340, height: 214, borderRadius: 14, background: '#2A5C51', padding: 18, display: 'flex', gap: 16 }}>
                  <div style={{ width: 92, height: 116, borderRadius: 8, background: '#4A7D71', display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon n="user" s={44} /></div>
                  <div className="col" style={{ gap: 6, flex: 1, fontSize: 12 }}>
                    <span style={{ opacity: 0.7 }}>Name</span><b>{a.owner}</b>
                    <span style={{ opacity: 0.7 }}>Identity number</span><b className="num">{a.cnic}</b>
                    <span style={{ opacity: 0.7 }}>{doc === 0 ? `Date of birth ${a.dob}` : `Issued ${a.issue}`}</span>
                  </div>
                </div>
              )}
              {doc === 2 && <div style={{ width: 240, height: 300, borderRadius: '50%', background: '#2A5C51', display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon n="face" s={120} w={1} /></div>}
              {doc > 2 && (
                <div style={{ width: 380, height: 250, borderRadius: 12, background: '#2A5C51', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 10 }}>
                  {doc === 3 && <div style={{ background: '#C8F25C', color: '#1F2A05', fontWeight: 800, padding: '8px 16px', borderRadius: 6 }}>{a.shop}</div>}
                  <Icon n={doc === 5 ? 'pos' : 'store'} s={64} w={1.2} />
                  <span style={{ fontSize: 12, opacity: 0.8 }}>{DOCS[doc]} · uploaded {dateTime(a.submittedAt)}</span>
                </div>
              )}
            </div>
          </div>
          <div className="grid g-3" style={{ gap: 8 }}>
            <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start' }}><span className="lb">Mobile</span>{a.phone}</div>
            <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start' }}><span className="lb">Business</span>{a.btype} · {a.years}</div>
            <div className="chk" style={{ flexDirection: 'column', alignItems: 'flex-start' }}><span className="lb">Expected sales</span>{a.sales}</div>
          </div>
        </div>

        <div className="col" style={{ flex: '1 1 360px', gap: 16 }}>
          <div className="card">
            <h3>Automated checks</h3>
            {autoChecks.map(([t, d, pass]) => (
              <div className="chk" key={t}>
                <span style={{ color: pass ? 'var(--ok)' : 'var(--er)' }}><Icon n={pass ? 'check' : 'alert'} w={2.4} /></span>
                <span style={{ flex: 1 }}>{t}<span className="mu" style={{ display: 'block', fontWeight: 600, fontSize: 12 }}>{d}</span></span>
                <Pill tone={pass ? 'p-ok' : 'p-er'}>{pass ? 'Pass' : 'Fail'}</Pill>
              </div>
            ))}
            <div className="chk" style={{ background: 'var(--was)' }}>
              <span style={{ color: 'var(--wa)' }}><Icon n="eye" /></span>
              <span style={{ flex: 1 }}>Address and shop photo review<span className="mu" style={{ display: 'block', fontWeight: 600, fontSize: 12 }}>Manual check by reviewer</span></span>
              {manual === null ? (
                <>
                  <button className="btn sm b-pr" onClick={() => setManual(true)}>Pass</button>
                  <button className="btn sm b-ou" onClick={() => setManual(false)}>Fail</button>
                </>
              ) : (
                <button className="lnk" onClick={() => setManual(null)}><Pill tone={manual ? 'p-ok' : 'p-er'}>{manual ? 'Pass' : 'Fail'}</Pill></button>
              )}
            </div>
          </div>

          <div className="card">
            <h3>Reviewer checklist</h3>
            {CHECKLIST.map((c, i) => (
              <button key={c} className="row" role="checkbox" aria-checked={checks[i]} style={{ border: 0, background: 'transparent', font: 'inherit', color: 'inherit', cursor: 'pointer', textAlign: 'left', padding: '4px 0' }} onClick={() => setChecks(checks.map((x, j) => (j === i ? !x : x)))}>
                <span className={checks[i] ? 'box on' : 'box'}>{checks[i] && <Icon n="check" s={14} w={3} />}</span>
                <span style={{ fontSize: 13.5 }}>{c}</span>
              </button>
            ))}
            <label className="fld"><span className="lb">Comments</span><textarea className="in" rows={2} value={comment} onChange={(e) => setComment(e.target.value)} placeholder="Internal comment for this review" /></label>
            <button className="btn sm b-se" style={{ alignSelf: 'flex-start' }} disabled={!comment.trim()} onClick={() => { update((d) => void findApp(d, a.id)!.reviewNotes.unshift({ who: d.admin.user, at: Date.now(), text: comment.trim() })); setComment(''); toast('Comment saved'); }}>Save comment</button>
            {a.reviewNotes.map((n, i) => <div className="tl" key={i}><span className="tld" /><div><b style={{ fontSize: 13 }}>{n.who}</b> <span className="mu" style={{ fontSize: 12 }}>{dateTime(n.at)}</span><div style={{ fontSize: 13.5 }}>{n.text}</div></div></div>)}
          </div>

          <div className="card">
            <KV k="Plan requested" v={`${a.plan} · ${a.qty} terminal(s) · ${a.own}`} />
            <KV k="Settlement" v={`${a.bank} · ${a.iban.replace(/\s/g, '').slice(0, 4)} •••• ${a.iban.replace(/\s/g, '').slice(-4)}`} />
            <KV k="Agent services" v={a.agent ? 'Requested' : 'No'} />
            {a.visit && <KV k="Shop visit" v={a.visit} />}
            {open ? (
              <>
                <span className="mu" style={{ fontSize: 12.5 }}>{canApprove ? 'All checks complete' : 'Tick the checklist and pass the shop photo review to approve'}</span>
                <div className="row wrap">
                  <button className="btn b-pr" style={{ flex: 1 }} disabled={!canApprove} onClick={async () => {
                    if (!(await confirm({ title: `Approve ${a.shop}?`, body: 'The merchant moves to "Approved — awaiting device" and appears in Merchants. Next you will assign a terminal.', ok: 'Approve' }))) return;
                    const mid = approveApplication(a.id);
                    toast(`${a.shop} approved as ${mid}. Assign a terminal next.`);
                    router.push(`/admin/terminals?tab=dispatch&mid=${mid}`);
                  }}>Approve</button>
                  <button className="btn b-ou" style={{ flex: 1 }} onClick={async () => {
                    const r = await confirm({ title: 'Request more information', body: `Choose what ${a.owner} must re-upload. They see this on their status page.`, checks: ['CNIC front', 'CNIC back', 'Selfie', 'Shop front with signboard', 'Inside shop', 'Counter', 'Bank statement'], reason: 'Message to applicant', ok: 'Send request' });
                    if (r) { requestMoreInfo(a.id, r.checks, r.reason); toast(`Request sent to ${a.owner}`); }
                  }}>Request more info</button>
                  <button className="btn b-ou" style={{ flex: 1, color: 'var(--er)' }} onClick={async () => {
                    const r = await confirm({ title: `Reject ${a.shop}?`, body: 'The applicant sees this reason and can contact support.', reason: 'Reason shown to applicant', danger: true, ok: 'Reject application' });
                    if (r) { rejectApplication(a.id, r.reason); toast('Application rejected'); }
                  }}>Reject</button>
                </div>
                {a.stage < 2 && <button className="btn sm b-gh" style={{ alignSelf: 'flex-start' }} onClick={() => { requestVisit(a.id); toast('Visit requested. The merchant can now book a slot.'); }}><Icon n="pin" s={14} /> Request shop verification visit</button>}
              </>
            ) : (
              <div className="row wrap"><Pill>{a.status}</Pill>{a.merchantId && <Link className="lnk" href={`/admin/merchants/view?id=${a.merchantId}`}>Open merchant {a.merchantId}</Link>}{a.rejectReason && <span className="mu">{a.rejectReason}</span>}</div>
            )}
          </div>

          <div className="card">
            <h3>History</h3>
            {a.history.map((h, i) => <div className="tl" key={i}><span className="tld" /><div><div className="b" style={{ fontSize: 13 }}>{h.text}</div><div className="mu" style={{ fontSize: 12 }}>{dateTime(h.at)}</div></div></div>)}
          </div>
        </div>
      </div>
    </>
  );
}
