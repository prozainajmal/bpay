import type { Application, Customer, Merchant, State, Terminal, Txn } from './types';

const DAY = 86400000;

/** Time today (or n days ago) at h:m, so data always looks recent. */
export function at(daysAgo: number, h: number, m: number) {
  const d = new Date();
  d.setHours(h, m, 0, 0);
  return d.getTime() - daysAgo * DAY;
}

function M(id: string, name: string, city: string, area: string, cat: string, status: Merchant['status'], vol: number, risk: number, joined: string, owner: string, phone: string, plan: string): Merchant {
  return { id, name, city, area, cat, status, kyc: status === 'Rejected' || status === 'Pending' ? 'Basic' : 'Full', vol, risk, joined, owner, phone, plan, iban: `PK36 •••• •••• •••• ${id.slice(-4)}`, dailyLimit: 50000, notes: [] };
}

function T(id: string, serial: string, model: string, merchant: string, mid: string, status: Terminal['status'], bat: number, sig: number, ver: string, sensor: 'OK' | 'Warning', paper: 'OK' | 'Low', seen: string, city: string): Terminal {
  return { id, serial, model, merchant, mid, status, bat, sig, ver, sensor, paper, seen, city, location: mid ? [{ at: at(0, 9, 0), text: `${city} · at merchant address` }, { at: at(16, 13, 15), text: `${city} · activated` }] : [{ at: at(3, 11, 0), text: `${city} warehouse` }] };
}

function X(ref: string, daysAgo: number, h: number, m: number, custId: string, cust: string, merchant: string, mid: string, term: string, method: Txn['method'], amt: number, status: Txn['status'], city: string, risk: number, reason?: string): Txn {
  return { ref, at: at(daysAgo, h, m), custId, cust, merchant, mid, term, method, amt, status, city, risk, nadraMs: 700 + ((amt * 7) % 160), reason };
}

export function seed(): State {
  const merchants: Merchant[] = [
    M('BP-LHR-00418', 'Al-Madina General Store', 'Lahore', 'Gulberg III', 'Kiryana', 'Active', 1284500, 12, '14 Mar 2026', 'Muhammad Saleem', '+92 321 4455667', 'Kiryana Lite'),
    M('BP-ISB-00122', 'Shifa Pharmacy', 'Islamabad', 'G-9 Markaz', 'Pharmacy', 'Active', 962300, 34, '2 Apr 2026', 'Nadia Aslam', '+92 300 5512340', 'Standard'),
    M('BP-KHI-00287', 'Karachi Bakers', 'Karachi', 'Saddar', 'Bakery', 'Active', 742800, 18, '19 May 2026', 'Imran Qureshi', '+92 333 2109876', 'Standard'),
    M('BP-FSD-00093', 'Faisal Mobile Zone', 'Faisalabad', 'D Ground', 'Mobile shop', 'Active', 1105600, 71, '7 Jun 2026', 'Faisal Mehmood', '+92 301 7788990', 'Standard'),
    M('BP-PEW-00051', 'Peshawar Dry Fruits', 'Peshawar', 'Qissa Khwani', 'Kiryana', 'Active', 518900, 15, '23 Jul 2026', 'Gul Khan', '+92 345 9091122', 'Kiryana Lite'),
    M('BP-RWP-00176', 'Rawal Electronics', 'Rawalpindi', 'Saddar', 'Other', 'Suspended', 231400, 82, '11 Aug 2026', 'Kamran Butt', '+92 322 4567001', 'Standard'),
    M('BP-LHR-00455', 'Quick Cash Point', 'Lahore', 'Anarkali', 'Other', 'Rejected', 0, 88, '9 Nov 2026', 'Unverified', '+92 300 0000000', '—'),
  ];
  merchants[0].notes = [{ who: 'Hira Shah', at: at(16, 16, 10), text: 'Second terminal requested for evening rush. Approved pending stock.' }];

  const terminals: Terminal[] = [
    T('T-0042', 'BPX-24-008842', 'BPay P2 Pro', 'Al-Madina General Store', 'BP-LHR-00418', 'Online', 82, 4, '3.2.1', 'OK', 'OK', 'Just now', 'Lahore'),
    T('T-0117', 'BPX-24-009117', 'BPay P2 Pro', 'Shifa Pharmacy', 'BP-ISB-00122', 'Online', 64, 3, '3.2.1', 'Warning', 'OK', '1 min ago', 'Islamabad'),
    T('T-0118', 'BPX-24-009118', 'BPay P2 Pro', 'Shifa Pharmacy', 'BP-ISB-00122', 'Offline', 11, 0, '3.1.4', 'OK', 'Low', '2 h ago', 'Islamabad'),
    T('T-0205', 'BPX-24-010205', 'BPay P2', 'Karachi Bakers', 'BP-KHI-00287', 'Online', 91, 4, '3.2.1', 'OK', 'OK', 'Just now', 'Karachi'),
    T('T-0311', 'BPX-24-011311', 'BPay P2', 'Faisal Mobile Zone', 'BP-FSD-00093', 'Online', 57, 3, '3.2.0', 'OK', 'OK', 'Just now', 'Faisalabad'),
    T('T-0350', 'BPX-24-011350', 'BPay P2', 'Peshawar Dry Fruits', 'BP-PEW-00051', 'Online', 18, 2, '3.2.1', 'OK', 'Low', '3 min ago', 'Peshawar'),
    T('T-0099', 'BPX-23-004099', 'BPay P2', 'Rawal Electronics', 'BP-RWP-00176', 'Locked', 73, 3, '3.1.4', 'OK', 'OK', '25 min ago', 'Rawalpindi'),
    T('T-0401', 'BPX-25-014401', 'BPay P2 Pro', '—', '', 'In warehouse', 100, 0, '3.2.1', 'OK', 'OK', 'Karachi warehouse', 'Karachi'),
    T('T-0402', 'BPX-25-014402', 'BPay P2 Pro', '—', '', 'In warehouse', 100, 0, '3.2.1', 'OK', 'OK', 'Karachi warehouse', 'Karachi'),
    T('T-0403', 'BPX-25-014403', 'BPay P2', '—', '', 'In warehouse', 100, 0, '3.2.1', 'OK', 'OK', 'Lahore warehouse', 'Lahore'),
  ];

  const customers: Customer[] = [
    { id: 'C-100231', name: 'Ahmed Raza', phone: '+92 300 1234567', cnic: '35202-1234567-3', city: 'Lahore', kyc: 'Level 2', thumb: 'Active', fingers: 4, limit: 25000, bal: 8500, pot: 22000, banks: 'Partner Bank PK36 •••• 4821; Any bank via Raast PK19 •••• 0937', devices: 'iPhone 14 (Lahore), Samsung Galaxy A54 (Lahore)', joined: '3 Feb 2026', blocked: false, notes: [] },
    { id: 'C-100298', name: 'Fatima Khan', phone: '+92 321 4567890', cnic: '37405-7654321-2', city: 'Rawalpindi', kyc: 'Level 2', thumb: 'Active', fingers: 3, limit: 15000, bal: 12740, pot: 5000, banks: 'Partner Bank PK44 •••• 1290', devices: 'Samsung Galaxy S23 (Rawalpindi)', joined: '18 Feb 2026', blocked: false, notes: [] },
    { id: 'C-100344', name: 'Usman Ali', phone: '+92 333 9876543', cnic: '42101-2345678-9', city: 'Karachi', kyc: 'Level 2', thumb: 'Active', fingers: 2, limit: 10000, bal: 3150, pot: 0, banks: 'Any bank via Raast PK71 •••• 5512', devices: 'Infinix Note 30 (Karachi)', joined: '6 Mar 2026', blocked: false, notes: [] },
    { id: 'C-100412', name: 'Ayesha Siddiqui', phone: '+92 345 1122334', cnic: '61101-8765432-4', city: 'Islamabad', kyc: 'Level 1', thumb: 'Not enrolled', fingers: 0, limit: 0, bal: 1980, pot: 0, banks: 'None', devices: 'iPhone 13 (Islamabad)', joined: '2 Oct 2026', blocked: false, notes: [] },
    { id: 'C-100457', name: 'Bilal Hussain', phone: '+92 301 5566778', cnic: '33100-3456789-1', city: 'Faisalabad', kyc: 'Level 2', thumb: 'Frozen', fingers: 4, limit: 25000, bal: 640, pot: 0, banks: 'Partner Bank PK09 •••• 3307', devices: 'Oppo A78 (Faisalabad)', joined: '21 Apr 2026', blocked: false, notes: [] },
  ];

  const txns: Txn[] = [
    X('BP2611-48213', 0, 14, 32, 'C-100231', 'Ahmed Raza', 'Al-Madina General Store', 'BP-LHR-00418', 'T-0042', 'Thumb Pay', 2350, 'Success', 'Lahore', 12),
    X('BP2611-48207', 0, 14, 31, 'C-100344', 'Usman Ali', 'Karachi Bakers', 'BP-KHI-00287', 'T-0205', 'Thumb Pay', 780, 'Success', 'Karachi', 9),
    X('BP2611-48199', 0, 14, 29, 'C-100298', 'Fatima Khan', 'Shifa Pharmacy', 'BP-ISB-00122', 'T-0117', 'Thumb + PIN', 6400, 'Success', 'Islamabad', 28),
    X('BP2611-48194', 0, 14, 27, '', 'Unknown', 'Shifa Pharmacy', 'BP-ISB-00122', 'T-0117', 'Thumb Pay', 3100, 'Blocked', 'Islamabad', 96, 'Fake finger detected (rule R-07)'),
    X('BP2611-48188', 0, 14, 25, 'C-100457', 'Bilal Hussain', 'Faisal Mobile Zone', 'BP-FSD-00093', 'T-0311', 'Cash withdrawal', 10000, 'Success', 'Faisalabad', 74),
    X('BP2611-48180', 0, 14, 22, 'C-100871', 'Kashif Mehmood', 'Peshawar Dry Fruits', 'BP-PEW-00051', 'T-0350', 'Thumb Pay', 1450, 'Success', 'Peshawar', 11),
    X('BP2611-48172', 0, 14, 20, 'C-100522', 'Sadia Noor', 'Al-Madina General Store', 'BP-LHR-00418', 'T-0042', 'QR', 540, 'Success', 'Lahore', 6),
    X('BP2611-48166', 0, 14, 18, 'C-100690', 'Imran Butt', 'Karachi Bakers', 'BP-KHI-00287', 'T-0205', 'Thumb Pay', 2200, 'Failed', 'Karachi', 15, 'NADRA no match after 2 tries'),
    X('BP2611-48151', 0, 14, 14, 'C-100733', 'Waqas Javed', 'Faisal Mobile Zone', 'BP-FSD-00093', 'T-0311', 'Cash withdrawal', 15000, 'Success', 'Faisalabad', 69),
    X('BP2611-48140', 0, 14, 10, 'C-100219', 'Hina Rauf', 'Al-Madina General Store', 'BP-LHR-00418', 'T-0042', 'Thumb Pay', 960, 'Refunded', 'Lahore', 8),
    X('BP2611-45530', 1, 19, 40, 'C-100231', 'Ahmed Raza', 'Karachi Bakers', 'BP-KHI-00287', 'T-0205', 'QR', 1180, 'Success', 'Karachi', 10),
  ];

  const app = (o: Partial<Application> & Pick<Application, 'id' | 'shop' | 'owner' | 'city' | 'area' | 'cat'>): Application => ({
    phone: '+92 300 0000000',
    cnic: '00000-0000000-0',
    email: '',
    issue: '01/01/2018',
    dob: '01/01/1985',
    addr: `${o.area}, ${o.city}`,
    btype: 'Sole proprietor',
    ntn: '',
    years: '3 to 5 years',
    sales: 'Rs 100,000 – 500,000',
    open: '9:00 AM',
    close: '10:00 PM',
    pin: { x: 50, y: 50 },
    bank: 'Partner Bank',
    iban: 'PK11 PBNK 0000 1234 5678 0451',
    title: o.owner.toUpperCase(),
    plan: 'Standard',
    qty: 1,
    own: 'Rent',
    agent: false,
    delivery: 'Same as shop address',
    submittedAt: at(0, 9, 0),
    assignee: 'Unassigned',
    status: 'Submitted',
    stage: 0,
    faceMatch: 92,
    history: [{ at: o.submittedAt ?? at(0, 9, 0), text: 'Application submitted' }],
    reviewNotes: [],
    ...o,
  });

  const applications: Application[] = [
    app({ id: 'BPM-2026-11-0868', shop: 'Bismillah Kiryana', owner: 'Rashid Ali', city: 'Hyderabad', area: 'Latifabad Unit 7', cat: 'Kiryana', phone: '+92 300 3344556', cnic: '41303-4456721-1', submittedAt: at(0, 8, 52), assignee: 'Omar Farooq', status: 'In review', stage: 1, plan: 'Kiryana Lite', faceMatch: 91 }),
    app({ id: 'BPM-2026-11-0855', shop: 'Quetta Fresh Mart', owner: 'Naseebullah Kakar', city: 'Quetta', area: 'Jinnah Road', cat: 'Kiryana', phone: '+92 333 7788112', cnic: '54400-2234519-5', submittedAt: at(1, 15, 40), assignee: 'Hira Shah', status: 'In review', stage: 1, plan: 'Kiryana Lite', faceMatch: 89 }),
    app({ id: 'BPM-2026-11-0861', shop: 'Sialkot Sports Corner', owner: 'Zeeshan Iqbal', city: 'Sialkot', area: 'Paris Road', cat: 'Other', phone: '+92 345 6677889', cnic: '34603-9981234-9', submittedAt: at(1, 11, 5), assignee: 'Hira Shah', status: 'More info', stage: 1, qty: 2, moreInfo: { items: ['Shop front with signboard'], message: 'The signboard is not readable. Please retake it in daylight.', at: at(1, 13, 0) } }),
    app({ id: 'BPM-2026-11-0849', shop: 'Multan Cloth House', owner: 'Asif Bhatti', city: 'Multan', area: 'Hussain Agahi', cat: 'Clothing', phone: '+92 306 6611223', cnic: '36302-5512398-2', submittedAt: at(2, 18, 18), faceMatch: 96 }),
  ];

  return {
    version: 1,
    counter: 48214,
    admin: { authed: false, expired: false, user: 'Sana Malik', role: 'Super Admin' },
    liveFeed: true,
    merchants,
    applications,
    myApplicationId: null,
    draft: null,
    terminals,
    customers,
    txns,
    alerts: [
      { id: 'AL-2381', sev: 'Critical', type: 'Fake finger', text: '3 fake-finger attempts at T-0117 in 10 minutes', entity: 'T-0117 · Shifa Pharmacy', at: at(0, 14, 27), status: 'Open', owner: 'Unassigned' },
      { id: 'AL-2379', sev: 'High', type: 'Impossible travel', text: 'Customer used Thumb Pay in Lahore and Karachi within 40 minutes', entity: 'C-100231 · Ahmed Raza', at: at(0, 13, 58), status: 'Open', owner: 'Unassigned' },
      { id: 'AL-2374', sev: 'Critical', type: 'Duress finger', text: 'Duress finger used, Fatima Khan, Rawalpindi', entity: 'C-100298 · Fatima Khan', at: at(0, 11, 22), status: 'Investigating', owner: 'Hira Shah' },
      { id: 'AL-2376', sev: 'Medium', type: 'Refund abuse', text: 'Merchant refund rate 18% (avg 2%)', entity: 'BP-RWP-00176 · Rawal Electronics', at: at(0, 12, 40), status: 'Investigating', owner: 'Omar Farooq' },
      { id: 'AL-2370', sev: 'High', type: 'Velocity', text: 'High-velocity cash withdrawals at Faisal Mobile Zone', entity: 'BP-FSD-00093 · Faisal Mobile Zone', at: at(0, 10, 5), status: 'Open', owner: 'Unassigned' },
      { id: 'AL-2362', sev: 'Low', type: 'Device', text: 'T-0118 offline for 2 hours during business hours', entity: 'T-0118 · Shifa Pharmacy', at: at(0, 9, 30), status: 'Resolved', owner: 'System' },
    ],
    cases: [
      { id: 'CASE-1182', title: 'Duress finger used by Fatima Khan', entity: 'C-100298 · Fatima Khan', sev: 'Critical', owner: 'Hira Shah', status: 'Investigating', opened: at(0, 11, 24), tx: 'BP2611-48199', notes: [{ who: 'Hira Shah', at: at(0, 11, 31), text: 'Called customer on registered number. She is safe. Payment of Rs 6,400 held.' }, { who: 'System', at: at(0, 11, 24), text: 'Case opened automatically from alert AL-2374.' }] },
      { id: 'CASE-1179', title: 'Refund abuse at Rawal Electronics', entity: 'BP-RWP-00176 · Rawal Electronics', sev: 'High', owner: 'Omar Farooq', status: 'Pending action', opened: at(1, 16, 2), tx: 'BP2611-48140', notes: [{ who: 'Omar Farooq', at: at(1, 17, 10), text: '14 refunds to 3 customers in 2 days. Merchant suspended pending documents.' }] },
    ],
    rules: [
      { id: 'R-01', name: 'Thumb Pay cap', cond: 'IF method = Thumb Pay AND amount > Rs 25,000', act: 'Block', on: true, hits: 2 },
      { id: 'R-02', name: 'PIN above threshold', cond: 'IF method = Thumb Pay AND amount > Rs 5,000', act: 'Require BPay PIN', on: true, hits: 41 },
      { id: 'R-04', name: 'Impossible travel', cond: 'IF 2 cities > 300 km apart AND within 60 min', act: 'Freeze and alert', on: true, hits: 1 },
      { id: 'R-07', name: 'Fake finger at terminal', cond: 'IF liveness failed AND attempts ≥ 3 in 10 min', act: 'Lock terminal and alert', on: true, hits: 3 },
      { id: 'R-09', name: 'Refund abuse', cond: 'IF merchant refund rate > 10% over 7 days', act: 'Alert risk team', on: true, hits: 1 },
      { id: 'R-12', name: 'Agent cash velocity', cond: 'IF cash withdrawals > 5 per hour at one merchant', act: 'Alert risk team', on: false, hits: 0 },
    ],
    blocklist: { Devices: ['IMEI 35-209900-176148-1', 'IMEI 86-451203-998812-4'], CNICs: ['35202-•••••••-9 (impersonation)', '42101-•••••••-5 (fake documents)'], IBANs: ['PK70 •••• •••• •••• 2231 (mule account)'] },
    settlements: [
      { id: 'STL-1811', date: 'Today', merchants: 1248, amt: 4812300, st: 'Pending' },
      { id: 'STL-1711', date: 'Yesterday', merchants: 1239, amt: 4598940, st: 'Processing' },
      { id: 'STL-1611', date: '2 days ago', merchants: 1231, amt: 4402115, st: 'Paid' },
      { id: 'STL-1511', date: '3 days ago', merchants: 1226, amt: 4377820, st: 'Paid' },
      { id: 'STL-1411', date: '4 days ago', merchants: 1220, amt: 3988400, st: 'Failed' },
    ],
    payouts: [
      { id: 'PO-88412', merchant: 'Peshawar Dry Fruits', amt: 18240, why: 'Beneficiary bank timeout', st: 'Failed' },
      { id: 'PO-88407', merchant: 'Karachi Bakers', amt: 24780, why: 'IBAN title changed', st: 'Failed' },
      { id: 'PO-88399', merchant: 'Shifa Pharmacy', amt: 31050, why: 'Partner Bank maintenance window', st: 'Failed' },
    ],
    unmatched: [
      { id: 'UM-1', ref: 'BP2611-30218', src: 'BPay ledger only', amt: 1250, note: 'Bank credit not received' },
      { id: 'UM-2', ref: 'RAAST-77120931', src: 'Bank only', amt: 3240, note: 'No matching ledger entry' },
      { id: 'UM-3', ref: 'BP2611-30544', src: 'Amount differs', amt: 10, note: 'Ledger Rs 2,410 vs bank Rs 2,400' },
      { id: 'UM-4', ref: 'BP2611-31002', src: 'BPay ledger only', amt: 2000, note: 'Pending at Partner Bank' },
      { id: 'UM-5', ref: 'RAAST-77121877', src: 'Bank only', amt: 2240, note: 'Duplicate bank debit' },
    ],
    plans: [
      { id: 'standard', name: 'Standard', mdr: 1.0, qr: 0.5, rent: 1500 },
      { id: 'lite', name: 'Kiryana Lite', mdr: 0.8, qr: 0.5, rent: 999 },
    ],
    agentCommission: { withdrawal: 20, deposit: 10 },
    tickets: [
      { id: 'TK-5521', from: 'Ahmed Raza', kind: 'Customer', cat: 'Thumb Pay', pri: 'Medium', st: 'Open', sub: 'Asked about Rs 2,350 payment at Al-Madina', msgs: [{ who: 'Ahmed Raza', text: 'I got an alert for Rs 2,350 at Al-Madina General Store. Just checking it went through.', internal: false, at: at(0, 14, 40) }] },
      { id: 'TK-5519', from: 'Shifa Pharmacy', kind: 'Merchant', cat: 'Terminal', pri: 'High', st: 'Open', sub: 'T-0118 not turning on', msgs: [{ who: 'Nadia Aslam', text: 'Our second terminal is not turning on since this morning.', internal: false, at: at(0, 10, 2) }, { who: 'Omar Farooq', text: 'Battery at 11% when it dropped. Likely charger issue.', internal: true, at: at(0, 10, 30) }] },
      { id: 'TK-5512', from: 'Bilal Hussain', kind: 'Customer', cat: 'Account', pri: 'Low', st: 'Waiting', sub: 'Why is my Thumb Pay frozen?', msgs: [{ who: 'Bilal Hussain', text: 'My Thumb Pay is frozen. I did not do it.', internal: false, at: at(1, 18, 0) }] },
    ],
    audit: [
      { who: 'Hira Shah', role: 'KYC Reviewer', action: 'Opened application BPM-2026-11-0868', reason: '—', at: at(0, 13, 48) },
      { who: 'Bilal Ahmed', role: 'Operations', action: 'Pushed app update 3.2.1 to 214 terminals', reason: 'Scheduled release', at: at(0, 9, 0) },
    ],
    limits: { pin: 5000, cap: 25000 },
    templates: {
      'Thumb Pay alert': 'BPay: {amount} paid by thumb at {merchant} on {date}. Not you? Reply BLOCK or call 042 111 227 729.',
      'Merchant approved': 'BPay: Congratulations {owner}! {shop} is approved. Your terminal will arrive in 2-3 days. Activation code: {code}.',
      OTP: 'BPay: Your code is {otp}. It expires in 5 minutes. Never share it with anyone.',
      'Thumb Pay frozen': 'BPay: Thumb Pay is frozen on your account. Unfreeze in the app with your passcode.',
    },
    perms: {},
    dark: false,
  };
}

/** Saved details used by the application support shortcut. */
export const HASSAN: Partial<Application> = {
  phone: '+92 312 3456789',
  owner: 'Hassan Javed',
  cnic: '42201-8834512-7',
  issue: '03/08/2018',
  dob: '12/05/1986',
  email: 'hassan.medical@mail.pk',
  shop: 'Hassan Medical Store',
  btype: 'Sole proprietor',
  cat: 'Pharmacy',
  ntn: '',
  years: '5 to 10 years',
  sales: 'Rs 500,000 – 1,500,000',
  addr: 'Shop 14, Tariq Road, PECHS Block 2, Karachi',
  city: 'Karachi',
  area: 'Tariq Road',
  open: '9:00 AM',
  close: '11:00 PM',
  pin: { x: 56, y: 44 },
  bank: 'Partner Bank',
  iban: 'PK62 PBNK 0000 4412 3398 1873',
  title: 'HASSAN JAVED',
  plan: 'Standard',
  qty: 1,
  own: 'Rent',
  agent: true,
  delivery: 'Same as shop address',
};
