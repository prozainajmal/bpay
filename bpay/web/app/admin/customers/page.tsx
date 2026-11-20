'use client';

import { useRouter } from 'next/navigation';
import { useState } from 'react';
import Icon from '@/components/Icon';
import { Pill, useUI } from '@/components/ui';
import { maskCnic, maskPhone, parseAmount, rs } from '@/lib/format';
import { addCustomer, useStore } from '@/lib/store';

export default function Customers() {
  const s = useStore();
  const router = useRouter();
  const { toast } = useUI();
  const [q, setQ] = useState('');
  const [adding, setAdding] = useState(false);
  const [n, setN] = useState({ name: '', phone: '+92 3', cnic: '', city: 'Lahore', bal: '5,000', limit: '10,000' });
  const Q = q.toLowerCase().replace(/\s/g, '');
  const list = s.customers.filter((c) => !Q || (c.name + c.phone + c.cnic.slice(0, 5)).toLowerCase().replace(/\s/g, '').includes(Q));
  return (
    <>
      <div className="row sb wrap">
        <div><h1 className="h1">Customers</h1><p className="sub">Identity data is masked by default. Revealing it needs a reason and is logged.</p></div>
        <button className="btn b-pr" onClick={() => setAdding(!adding)}><Icon n="plus" s={16} /> Add customer</button>
      </div>
      {adding && (
        <div className="card">
          <h3>New customer</h3>
          <div className="grid g-3">
            <label className="fld"><span className="lb">Full name</span><input className="in" value={n.name} onChange={(e) => setN({ ...n, name: e.target.value })} /></label>
            <label className="fld"><span className="lb">Mobile</span><input className="in" value={n.phone} onChange={(e) => setN({ ...n, phone: e.target.value })} /></label>
            <label className="fld"><span className="lb">CNIC</span><input className="in" value={n.cnic} onChange={(e) => setN({ ...n, cnic: e.target.value })} placeholder="35202-1234567-1" /></label>
            <label className="fld"><span className="lb">City</span><select className="in" value={n.city} onChange={(e) => setN({ ...n, city: e.target.value })}>{['Lahore', 'Karachi', 'Islamabad', 'Rawalpindi', 'Faisalabad', 'Peshawar'].map((c) => <option key={c}>{c}</option>)}</select></label>
            <label className="fld"><span className="lb">Opening balance (Rs)</span><input className="in num" value={n.bal} onChange={(e) => setN({ ...n, bal: e.target.value })} /></label>
            <label className="fld"><span className="lb">Thumb Pay daily limit (Rs)</span><input className="in num" value={n.limit} onChange={(e) => setN({ ...n, limit: e.target.value })} /></label>
          </div>
          <button className="btn b-pr" style={{ alignSelf: 'flex-start' }} onClick={() => {
            if (n.name.trim().length < 3 || !/^\d{5}-\d{7}-\d$/.test(n.cnic)) return toast('Enter a name and a CNIC in the format 12345-1234567-1');
            const id = addCustomer({ name: n.name.trim(), phone: n.phone, cnic: n.cnic, city: n.city, kyc: 'Level 2', thumb: 'Active', fingers: 4, limit: Math.min(25000, parseAmount(n.limit)), bal: parseAmount(n.bal), pot: 0, banks: 'None', devices: 'Demo phone' });
            setAdding(false);
            toast(`${n.name} added as ${id}`);
          }}>Create customer</button>
        </div>
      )}
      <label className="row" style={{ maxWidth: 420, background: 'var(--sf)', border: '1.5px solid var(--ln)', borderRadius: 11, padding: '0 10px', height: 40, color: 'var(--mu)' }}>
        <Icon n="search" s={16} />
        <input style={{ border: 0, background: 'transparent', font: 'inherit', color: 'var(--tx)', flex: 1, outline: 'none' }} placeholder="Phone, name or first 5 digits of CNIC" value={q} onChange={(e) => setQ(e.target.value)} aria-label="Search customers" />
      </label>
      <div className="tw">
        <table className="tbl">
          <thead><tr><th>Customer</th><th>ID</th><th>Phone</th><th>CNIC</th><th>City</th><th>KYC</th><th>Thumb Pay</th><th className="r">Wallet</th></tr></thead>
          <tbody>
            {list.map((c) => (
              <tr key={c.id} className="ck" onClick={() => router.push(`/admin/customers/view?id=${c.id}`)}>
                <td className="b">{c.name}{c.blocked && <> <Pill tone="p-er">Blocked</Pill></>}</td><td className="mu">{c.id}</td><td>{maskPhone(c.phone)}</td><td>{maskCnic(c.cnic)}</td><td>{c.city}</td><td>{c.kyc}</td>
                <td><Pill tone={c.thumb === 'Active' ? 'p-ok' : c.thumb === 'Frozen' ? 'p-er' : 'p-mu'}>{c.thumb}</Pill></td><td className="r b">{rs(c.bal)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </>
  );
}
