'use client';

import { useRouter } from 'next/navigation';
import { useEffect, useState } from 'react';
import { Chips, Empty, Pill } from '@/components/ui';
import { dateTime, slaText } from '@/lib/format';
import { useStore } from '@/lib/store';

export default function Queue() {
  const s = useStore();
  const router = useRouter();
  const [f, setF] = useState<'Open' | 'All' | 'Approved' | 'Rejected'>('Open');
  const [, tick] = useState(0);
  useEffect(() => {
    const t = setInterval(() => tick((x) => x + 1), 30000); // keep SLA timers fresh
    return () => clearInterval(t);
  }, []);
  const list = s.applications
    .filter((a) => f === 'All' || (f === 'Open' ? a.status !== 'Approved' && a.status !== 'Rejected' : a.status === f))
    .sort((a, b) => (a.status === 'Submitted' ? -1 : 0) - (b.status === 'Submitted' ? -1 : 0) || b.submittedAt - a.submittedAt);
  return (
    <>
      <div>
        <h1 className="h1">Onboarding and KYC review</h1>
        <p className="sub">Applications from BPay for Business arrive here instantly. SLA is 8 hours from submission.</p>
      </div>
      <Chips options={['Open', 'All', 'Approved', 'Rejected'] as const} value={f} onChange={setF} />
      {list.length === 0 ? (
        <Empty title="Queue is empty" sub="Submit an application on BPay for Business to see it here." />
      ) : (
        <div className="tw">
          <table className="tbl">
            <thead><tr><th>Application</th><th>Shop</th><th>Owner</th><th>City</th><th>Category</th><th>Submitted</th><th>SLA</th><th>Assignee</th><th>Status</th></tr></thead>
            <tbody>
              {list.map((a) => {
                const sla = slaText(a.submittedAt, a.status);
                return (
                  <tr key={a.id} className="ck" onClick={() => router.push(`/admin/onboarding/view?id=${a.id}`)}>
                    <td className="b">{a.id}</td><td className="b">{a.shop}</td><td>{a.owner}</td><td>{a.city}</td><td>{a.cat}</td><td className="mu">{dateTime(a.submittedAt)}</td>
                    <td><Pill tone={sla.cls}>{sla.text}</Pill></td><td>{a.assignee}</td><td><Pill>{a.status}</Pill></td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}
    </>
  );
}
