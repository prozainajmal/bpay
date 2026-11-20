'use client';

import { useSyncExternalStore } from 'react';
import { seed } from './seed';
import type { Application, Customer, Merchant, State, Terminal, Txn } from './types';

/**
 * One shared database in the browser's localStorage. The Admin portal and
 * the Business site read and write the same key, so an application submitted in
 * one tab shows up in the other immediately (storage events sync tabs).
 */
const KEY = 'bpay_web_v1';
let cache: State | null = null;
const listeners = new Set<() => void>();

function read(): State {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) {
      const s = JSON.parse(raw) as State;
      if (s.version === 1) return s;
    }
  } catch {
    /* fall through to seed */
  }
  const s = seed();
  localStorage.setItem(KEY, JSON.stringify(s));
  return s;
}

export function getState(): State {
  if (!cache) cache = read();
  return cache;
}

function emit() {
  listeners.forEach((l) => l());
}

/** Apply a change and save it. The draft is a copy, so mutate freely. */
export function update(fn: (d: State) => void) {
  const next = structuredClone(getState());
  fn(next);
  cache = next;
  localStorage.setItem(KEY, JSON.stringify(next));
  emit();
}

function subscribe(l: () => void) {
  listeners.add(l);
  const onStorage = (e: StorageEvent) => {
    if (e.key !== KEY) return;
    cache = e.newValue ? JSON.parse(e.newValue) : null;
    emit();
  };
  window.addEventListener('storage', onStorage);
  return () => {
    listeners.delete(l);
    window.removeEventListener('storage', onStorage);
  };
}

const serverSnapshot = seed();

/** React hook: the whole state, re-rendering on any change. */
export function useStore(): State {
  return useSyncExternalStore(subscribe, getState, () => serverSnapshot);
}

export function resetData() {
  const keepAuth = getState().admin.authed;
  const keepDark = getState().dark;
  update((d) => {
    Object.assign(d, seed());
    d.admin.authed = keepAuth;
    d.dark = keepDark;
  });
}

// ---------------- helpers ----------------

export const now = () => Date.now();

export function audit(d: State, action: string, reason = '—') {
  d.audit.unshift({ who: d.admin.user, role: d.admin.role, action, reason: reason || '—', at: now() });
}

function nextRef(d: State) {
  d.counter += 1;
  const t = new Date();
  return `BP${String(t.getFullYear()).slice(2)}${String(t.getMonth() + 1).padStart(2, '0')}-${d.counter}`;
}

export const findMerchant = (s: State, id: string) => s.merchants.find((m) => m.id === id);
export const findTerminal = (s: State, id: string) => s.terminals.find((t) => t.id === id);
export const findCustomer = (s: State, id: string) => s.customers.find((c) => c.id === id);
export const findApp = (s: State, id: string) => s.applications.find((a) => a.id === id);

export function usedToday(s: State, custId: string) {
  const start = new Date();
  start.setHours(0, 0, 0, 0);
  return s.txns
    .filter((t) => t.custId === custId && t.status === 'Success' && t.at >= start.getTime() && (t.method === 'Thumb Pay' || t.method === 'Thumb + PIN'))
    .reduce((a, t) => a + t.amt, 0);
}

// ---------------- transactions ----------------

export interface NewTxn {
  custId: string; // a customer id, or '' for a walk-in
  mid: string;
  term?: string;
  method: Txn['method'];
  amt: number;
  pin?: string;
  duress?: boolean;
  /** Name shown when the payer is not one of the stored customers. */
  name?: string;
}

/**
 * Records a payment exactly as the platform would: runs Thumb Pay rules,
 * checks the customer, merchant and terminal, then debits and credits.
 * Always creates a record (Success, Failed or Blocked) and returns it.
 */
export function recordTransaction(input: NewTxn): Txn {
  let created: Txn;
  update((d) => {
    const m = findMerchant(d, input.mid);
    const c = input.custId ? findCustomer(d, input.custId) : undefined;
    const term = input.term ? findTerminal(d, input.term) : d.terminals.find((t) => t.mid === input.mid && t.status === 'Online') ?? d.terminals.find((t) => t.mid === input.mid);
    const thumb = input.method === 'Thumb Pay' || input.method === 'Thumb + PIN';
    let method = input.method;
    if (thumb) method = input.amt > d.limits.pin ? 'Thumb + PIN' : 'Thumb Pay';

    let status = 'Success' as Txn['status'];
    let reason: string | undefined;
    const fail = (st: Txn['status'], r: string) => {
      if (status === 'Success') {
        status = st;
        reason = r;
      }
    };

    if (!m) fail('Failed', 'Unknown merchant');
    else if (m.status !== 'Active') fail('Failed', `Merchant is ${m.status.toLowerCase()}`);
    if (!term) fail('Failed', 'No terminal assigned to this merchant');
    else if (term.status === 'Locked') fail('Blocked', `Terminal ${term.id} is locked`);
    else if (term.status !== 'Online') fail('Failed', `Terminal ${term.id} is ${term.status.toLowerCase()}`);
    if (input.amt <= 0) fail('Failed', 'Amount must be above zero');
    if (thumb && input.amt > d.limits.cap && d.rules.find((r) => r.id === 'R-01')?.on !== false) fail('Blocked', `Above Rs ${d.limits.cap.toLocaleString('en-US')} Thumb Pay is not allowed (rule R-01)`);
    if (thumb && input.amt > d.limits.pin && input.pin !== undefined && input.pin !== '1234') fail('Failed', 'Wrong BPay PIN');
    if (c) {
      if (c.blocked) fail('Blocked', 'Customer account is blocked');
      if (thumb && c.thumb === 'Frozen') fail('Blocked', 'Customer froze Thumb Pay');
      if (thumb && c.thumb === 'Not enrolled') fail('Failed', 'Customer has not registered fingers');
      if (thumb && usedToday(d, c.id) + input.amt > c.limit) fail('Failed', `Over the customer's daily limit of Rs ${c.limit.toLocaleString('en-US')}`);
      if (input.method !== 'Cash deposit' && input.amt > c.bal) fail('Failed', 'Insufficient wallet balance');
    }
    if (d.blocklist.Devices.length && term && d.blocklist.Devices.some((x) => x.includes(term.serial))) fail('Blocked', 'Device is on the blocklist');

    const risk = Math.min(99, Math.round((input.amt / 25000) * 40 + (c ? 0 : 10) + (m?.risk ?? 20) / 3 + (input.method === 'Cash withdrawal' ? 15 : 0)));
    const t: Txn = {
      ref: nextRef(d),
      at: now(),
      custId: c?.id ?? `W-${100000 + Math.floor(Math.random() * 900)}`,
      cust: c?.name ?? input.name ?? 'Customer',
      merchant: m?.name ?? input.mid,
      mid: input.mid,
      term: term?.id ?? '—',
      method,
      amt: input.amt,
      status,
      reason,
      city: m?.city ?? '—',
      risk,
      nadraMs: 680 + Math.floor(Math.random() * 220),
    };
    if (status === 'Success') {
      if (input.duress) {
        t.status = 'Flagged';
        t.reason = 'Duress finger used — funds held';
        d.alerts.unshift({ id: `AL-${2400 + d.alerts.length}`, sev: 'Critical', type: 'Duress finger', text: `Duress finger used, ${t.cust}, ${t.city}`, entity: `${t.custId} · ${t.cust}`, at: now(), status: 'Open', owner: 'Unassigned' });
      }
      if (c) {
        if (input.method === 'Cash deposit') c.bal += input.amt;
        else c.bal -= input.amt;
      }
      if (m) m.vol += input.amt;
      if (term) term.seen = 'Just now';
    }
    if (status === 'Blocked') {
      d.alerts.unshift({ id: `AL-${2400 + d.alerts.length}`, sev: 'High', type: 'Blocked payment', text: `${reason} · Rs ${input.amt.toLocaleString('en-US')} at ${t.merchant}`, entity: `${t.term} · ${t.merchant}`, at: now(), status: 'Open', owner: 'Unassigned' });
    }
    d.txns.unshift(t);
    created = t;
  });
  return created!;
}

const NAMES = ['Hamza Tariq', 'Mariam Shah', 'Zubair Ahmed', 'Nida Farooq', 'Kashif Mehmood', 'Sadia Noor', 'Imran Butt', 'Rabia Aslam', 'Waqas Javed', 'Hina Rauf'];
const WALKIN_POOL = ['BP-LHR-00418', 'BP-KHI-00287', 'BP-ISB-00122', 'BP-PEW-00051', 'BP-FSD-00093'];

/** One random walk-in payment for the live feed. */
export function tickLive() {
  const s = getState();
  const active = WALKIN_POOL.filter((id) => findMerchant(s, id)?.status === 'Active');
  const extra = s.merchants.filter((m) => m.status === 'Active' && !WALKIN_POOL.includes(m.id) && s.terminals.some((t) => t.mid === m.id && t.status === 'Online')).map((m) => m.id);
  const pool = [...active, ...extra];
  if (!pool.length) return;
  const mid = pool[Math.floor(Math.random() * pool.length)];
  const r = Math.random();
  const method: Txn['method'] = r < 0.72 ? 'Thumb Pay' : r < 0.84 ? 'Thumb + PIN' : r < 0.95 ? 'QR' : 'Cash withdrawal';
  let amt = Math.round((300 + Math.random() * 4300) / 10) * 10;
  if (method === 'Thumb + PIN') amt += 5000;
  recordTransaction({ custId: '', mid, method, amt, name: NAMES[Math.floor(Math.random() * NAMES.length)] });
}

export function setTxnStatus(ref: string, st: Txn['status'], reason: string) {
  update((d) => {
    const t = d.txns.find((x) => x.ref === ref);
    if (!t) return;
    const prev = t.status;
    t.status = st;
    t.reason = reason;
    if ((st === 'Refunded' || st === 'Reversed') && prev === 'Success') {
      const c = findCustomer(d, t.custId);
      if (c) c.bal += t.amt;
      const m = findMerchant(d, t.mid);
      if (m) m.vol -= t.amt;
    }
    audit(d, `${st} ${ref}`, reason);
  });
}

// ---------------- merchant onboarding ----------------

export function nextAppId(s: State) {
  const n = s.applications.some((a) => a.id === 'BPM-2026-11-0873') ? 874 + s.applications.length : 873;
  return `BPM-2026-11-0${n}`;
}

export function submitApplication(a: Omit<Application, 'id' | 'submittedAt' | 'assignee' | 'status' | 'stage' | 'faceMatch' | 'history' | 'reviewNotes'>): string {
  let id = '';
  update((d) => {
    id = nextAppId(d);
    d.applications.unshift({ ...a, id, submittedAt: now(), assignee: 'Unassigned', status: 'Submitted', stage: 0, faceMatch: 94, history: [{ at: now(), text: 'Application submitted' }], reviewNotes: [] });
    d.myApplicationId = id;
    d.draft = null;
  });
  return id;
}

function appEvent(a: Application, text: string) {
  a.history.unshift({ at: now(), text });
}

export function startReview(id: string) {
  update((d) => {
    const a = findApp(d, id);
    if (!a || a.status !== 'Submitted') return;
    a.status = 'In review';
    a.stage = Math.max(a.stage, 1);
    if (a.assignee === 'Unassigned') a.assignee = d.admin.user;
    appEvent(a, `Review started by ${d.admin.user}`);
    audit(d, `Opened application ${id}`);
  });
}

export function requestVisit(id: string) {
  update((d) => {
    const a = findApp(d, id);
    if (!a) return;
    a.stage = 2;
    appEvent(a, 'Shop verification visit requested');
    audit(d, `Requested shop visit for ${id}`);
  });
}

export function bookVisit(id: string, slot: string) {
  update((d) => {
    const a = findApp(d, id);
    if (!a) return;
    a.visit = slot;
    appEvent(a, `Visit booked for ${slot}`);
  });
}

export function approveApplication(id: string): string | undefined {
  let mid: string | undefined;
  update((d) => {
    const a = findApp(d, id);
    if (!a) return;
    const code = { Karachi: 'KHI', Lahore: 'LHR', Islamabad: 'ISB', Rawalpindi: 'RWP', Peshawar: 'PEW', Faisalabad: 'FSD', Multan: 'MUX', Quetta: 'UET', Hyderabad: 'HDD', Sialkot: 'SKT' }[a.city] ?? 'PAK';
    mid = `BP-${code}-00${500 + d.merchants.length}`;
    const m: Merchant = {
      id: mid,
      name: a.shop,
      city: a.city,
      area: a.area,
      cat: a.cat,
      status: 'Approved — awaiting device',
      kyc: 'Full',
      vol: 0,
      risk: 14,
      joined: new Date().toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }),
      owner: a.owner,
      phone: a.phone,
      plan: a.plan,
      iban: `${a.iban.slice(0, 4)} •••• •••• •••• ${a.iban.replace(/\s/g, '').slice(-4)}`,
      dailyLimit: 50000,
      appId: a.id,
      notes: [{ who: d.admin.user, at: now(), text: `Created from application ${a.id}.` }],
    };
    d.merchants.unshift(m);
    a.status = 'Approved';
    a.stage = 3;
    a.merchantId = mid;
    a.moreInfo = undefined;
    appEvent(a, 'Application approved');
    audit(d, `Approved application ${id} as ${mid}`, 'All checks passed');
  });
  return mid;
}

export function rejectApplication(id: string, reason: string) {
  update((d) => {
    const a = findApp(d, id);
    if (!a) return;
    a.status = 'Rejected';
    a.rejectReason = reason;
    appEvent(a, 'Application not approved');
    audit(d, `Rejected application ${id}`, reason);
  });
}

export function requestMoreInfo(id: string, items: string[], message: string) {
  update((d) => {
    const a = findApp(d, id);
    if (!a) return;
    a.status = 'More info';
    a.moreInfo = { items, message, at: now() };
    appEvent(a, `More information requested: ${items.join(', ')}`);
    audit(d, `Requested more info on ${id}`, message);
  });
}

export function resubmitDocs(id: string) {
  update((d) => {
    const a = findApp(d, id);
    if (!a) return;
    a.status = 'In review';
    a.stage = Math.max(1, a.stage);
    appEvent(a, `Re-uploaded: ${a.moreInfo?.items.join(', ') ?? 'documents'}`);
    a.moreInfo = undefined;
  });
}

// ---------------- terminals ----------------

export function assignTerminal(tid: string, mid: string) {
  update((d) => {
    const t = findTerminal(d, tid);
    const m = findMerchant(d, mid);
    if (!t || !m) return;
    t.status = 'In transit';
    t.merchant = m.name;
    t.mid = m.id;
    t.city = m.city;
    t.seen = 'Packed at warehouse';
    t.dispatch = { stage: 0, code: '', courier: `TCS-${m.city.slice(0, 3).toUpperCase()}-${774100 + Math.floor(Math.random() * 99)}`, at: [now()] };
    t.location.unshift({ at: now(), text: 'Packed at warehouse' });
    const a = m.appId ? findApp(d, m.appId) : undefined;
    if (a) {
      a.terminalId = t.id;
      a.stage = 4;
      a.dispatchStage = 0;
      appEvent(a, `Terminal ${t.id} packed for delivery`);
    }
    audit(d, `Assigned ${tid} to ${mid}`);
  });
}

export function generateActivationCode(tid: string) {
  update((d) => {
    const t = findTerminal(d, tid);
    if (!t?.dispatch) return;
    const m = findMerchant(d, t.mid);
    const a = m?.appId ? findApp(d, m.appId) : undefined;
    t.dispatch.code = a?.id === 'BPM-2026-11-0873' ? '7K4-29Q' : `${rand3()}-${rand3()}`;
    if (a) {
      a.activationCode = t.dispatch.code;
      appEvent(a, 'Activation code sent by SMS');
    }
  });
}

function rand3() {
  const c = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  return Array.from({ length: 3 }, () => c[Math.floor(Math.random() * c.length)]).join('');
}

/** Moves a dispatched terminal one step: Packed → Shipped → Delivered → Activated. */
export function advanceDispatch(tid: string) {
  update((d) => {
    const t = findTerminal(d, tid);
    if (!t?.dispatch || t.dispatch.stage >= 3) return;
    t.dispatch.stage += 1;
    t.dispatch.at.push(now());
    const label = ['Packed', 'Shipped', 'Delivered', 'Activated'][t.dispatch.stage];
    t.location.unshift({ at: now(), text: label });
    t.seen = label;
    const m = findMerchant(d, t.mid);
    const a = m?.appId ? findApp(d, m.appId) : undefined;
    if (a) {
      a.dispatchStage = t.dispatch.stage;
      appEvent(a, `Terminal ${label.toLowerCase()}`);
    }
    if (t.dispatch.stage === 3) activate(d, t);
  });
}

function activate(d: State, t: Terminal) {
  t.status = 'Online';
  t.seen = 'Just now';
  t.bat = 100;
  t.sig = 4;
  const m = findMerchant(d, t.mid);
  if (m) m.status = 'Active';
  const a = m?.appId ? findApp(d, m.appId) : undefined;
  if (a) {
    a.stage = 5;
    a.dispatchStage = 3;
    appEvent(a, `Terminal ${t.id} activated`);
  }
  audit(d, `Activated ${t.id} for ${t.mid}`);
}

/** The merchant typing the activation code on their terminal (Business site). */
export function activateWithCode(appId: string, code: string): string | null {
  const s = getState();
  const a = findApp(s, appId);
  if (!a?.terminalId) return 'No terminal has been sent yet.';
  const t = findTerminal(s, a.terminalId);
  if (!t?.dispatch?.code) return 'Your activation code has not been generated yet.';
  if (t.dispatch.code.toUpperCase() !== code.trim().toUpperCase()) return 'That code does not match.';
  update((d) => {
    const tt = findTerminal(d, a.terminalId!)!;
    tt.dispatch!.stage = 3;
    tt.dispatch!.at.push(now());
    activate(d, tt);
  });
  return null;
}

export function patchTerminal(id: string, p: Partial<Terminal>, action?: string, reason?: string) {
  update((d) => {
    const t = findTerminal(d, id);
    if (!t) return;
    Object.assign(t, p);
    if (action) audit(d, action, reason);
  });
}

export function patchMerchant(id: string, p: Partial<Merchant>, action?: string, reason?: string) {
  update((d) => {
    const m = findMerchant(d, id);
    if (!m) return;
    Object.assign(m, p);
    if (action) audit(d, action, reason);
  });
}

export function patchCustomer(id: string, p: Partial<Customer>, action?: string, reason?: string) {
  update((d) => {
    const c = findCustomer(d, id);
    if (!c) return;
    Object.assign(c, p);
    if (action) audit(d, action, reason);
  });
}

export function openCase(title: string, entity: string, sev: State['cases'][number]['sev'], tx?: string, from = 'transaction review'): string {
  let id = '';
  update((d) => {
    id = `CASE-${1183 + d.cases.length}`;
    d.cases.unshift({ id, title, entity, sev, owner: d.admin.user, status: 'Investigating', opened: now(), tx, notes: [{ who: d.admin.user, at: now(), text: `Case opened from ${from}.` }] });
    audit(d, `Opened ${id}`, title);
  });
  return id;
}

export function addCustomer(c: Omit<Customer, 'id' | 'notes' | 'blocked' | 'joined'>): string {
  let id = '';
  update((d) => {
    id = `C-${100500 + d.customers.length}`;
    d.customers.push({ ...c, id, notes: [], blocked: false, joined: new Date().toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) });
    audit(d, `Created customer ${id}`, c.name);
  });
  return id;
}
