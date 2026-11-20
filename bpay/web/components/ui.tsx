'use client';

import { createContext, ReactNode, useCallback, useContext, useEffect, useRef, useState } from 'react';
import Icon from './Icon';

// ---------------- Toasts and confirmation modals ----------------

export interface ConfirmOpts {
  title: string;
  body?: ReactNode;
  ok?: string;
  danger?: boolean;
  /** Label for a required "reason" textarea (written to the audit log). */
  reason?: string;
  /** Optional single input, e.g. a new limit. */
  field?: { label: string; value: string };
  /** Optional multi-select checkboxes. */
  checks?: string[];
}

export interface ConfirmResult {
  reason: string;
  field: string;
  checks: string[];
}

interface UI {
  toast: (msg: string) => void;
  confirm: (o: ConfirmOpts) => Promise<ConfirmResult | null>;
}

const Ctx = createContext<UI>({ toast: () => {}, confirm: async () => null });
export const useUI = () => useContext(Ctx);

export function UIProvider({ children }: { children: ReactNode }) {
  const [toastMsg, setToast] = useState<string | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);
  const [modal, setModal] = useState<(ConfirmOpts & { resolve: (r: ConfirmResult | null) => void }) | null>(null);
  const [reason, setReason] = useState('');
  const [field, setField] = useState('');
  const [checks, setChecks] = useState<string[]>([]);

  const toast = useCallback((m: string) => {
    setToast(m);
    clearTimeout(timer.current);
    timer.current = setTimeout(() => setToast(null), 3000);
  }, []);

  const confirm = useCallback(
    (o: ConfirmOpts) =>
      new Promise<ConfirmResult | null>((resolve) => {
        setReason('');
        setField(o.field?.value ?? '');
        setChecks([]);
        setModal({ ...o, resolve });
      }),
    [],
  );

  const close = (r: ConfirmResult | null) => {
    modal?.resolve(r);
    setModal(null);
  };

  useEffect(() => {
    if (!modal) return;
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && close(null);
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  });

  const blocked = !!modal && ((!!modal.reason && reason.trim().length < 3) || (!!modal.checks && checks.length === 0));

  return (
    <Ctx.Provider value={{ toast, confirm }}>
      {children}
      {modal && (
        <div className="ov" onClick={() => close(null)}>
          <div className="modal" role="dialog" aria-modal="true" aria-label={modal.title} onClick={(e) => e.stopPropagation()}>
            <div className="row sb">
              <h2>{modal.title}</h2>
              <button className="ib" onClick={() => close(null)} aria-label="Close">
                <Icon n="close" />
              </button>
            </div>
            {modal.body && <div className="sub" style={{ color: 'var(--tx)', lineHeight: 1.55 }}>{modal.body}</div>}
            {modal.checks && (
              <div className="row wrap" style={{ gap: 8 }}>
                {modal.checks.map((c) => {
                  const on = checks.includes(c);
                  return (
                    <button key={c} className={on ? 'chip on' : 'chip'} onClick={() => setChecks(on ? checks.filter((x) => x !== c) : [...checks, c])}>
                      {on && <Icon n="check" s={14} w={3} />} {c}
                    </button>
                  );
                })}
              </div>
            )}
            {modal.field && (
              <label className="fld">
                <span className="lb">{modal.field.label}</span>
                <input className="in num" autoFocus value={field} onChange={(e) => setField(e.target.value)} />
              </label>
            )}
            {modal.reason && (
              <label className="fld">
                <span className="lb">{modal.reason}</span>
                <textarea className="in" rows={3} autoFocus={!modal.field} value={reason} onChange={(e) => setReason(e.target.value)} placeholder="Required. This is written to the audit log." />
              </label>
            )}
            <div className="row" style={{ justifyContent: 'flex-end' }}>
              <button className="btn b-se" onClick={() => close(null)}>
                Cancel
              </button>
              <button className={modal.danger ? 'btn b-de' : 'btn b-pr'} disabled={blocked} onClick={() => close({ reason: reason.trim(), field, checks })}>
                {modal.ok ?? 'Confirm'}
              </button>
            </div>
          </div>
        </div>
      )}
      {toastMsg && (
        <div className="toast" role="status">
          <span style={{ color: 'var(--ac)' }}>
            <Icon n="check" />
          </span>
          {toastMsg}
        </div>
      )}
    </Ctx.Provider>
  );
}

// ---------------- Small building blocks ----------------

const PILL: Record<string, string> = {
  Active: 'p-ok', Success: 'p-ok', Online: 'p-ok', Paid: 'p-ok', Resolved: 'p-ok', Approved: 'p-ok', Pass: 'p-ok',
  Pending: 'p-wa', 'In review': 'p-wa', Investigating: 'p-wa', Processing: 'p-wa', 'Pending action': 'p-wa', Waiting: 'p-wa', Flagged: 'p-wa', 'In transit': 'p-wa', Warning: 'p-wa', Low: 'p-wa', High: 'p-wa',
  Suspended: 'p-er', Failed: 'p-er', Blocked: 'p-er', Locked: 'p-er', Frozen: 'p-er', Open: 'p-er', Critical: 'p-er', Rejected: 'p-er',
  Submitted: 'p-in', 'In warehouse': 'p-in', 'Approved — awaiting device': 'p-in', Medium: 'p-in', New: 'p-in',
};

export function Pill({ children, tone }: { children: ReactNode; tone?: string }) {
  const cls = tone ?? (typeof children === 'string' ? PILL[children] : undefined) ?? 'p-mu';
  return <span className={`pill ${cls}`}>{children}</span>;
}

export function KV({ k, v }: { k: ReactNode; v: ReactNode }) {
  return (
    <div className="kv">
      <span>{k}</span>
      <span>{v}</span>
    </div>
  );
}

export function Tabs<T extends string>({ tabs, value, onChange }: { tabs: readonly T[]; value: NoInfer<T>; onChange: (t: NoInfer<T>) => void }) {
  return (
    <div className="tabs" role="tablist">
      {tabs.map((t) => (
        <button key={t} role="tab" aria-selected={t === value} className={t === value ? 'tab on' : 'tab'} onClick={() => onChange(t)}>
          {t}
        </button>
      ))}
    </div>
  );
}

export function Seg<T extends string>({ options, value, onChange }: { options: readonly T[]; value: NoInfer<T>; onChange: (t: NoInfer<T>) => void }) {
  return (
    <div className="seg">
      {options.map((o) => (
        <button key={o} className={o === value ? 'sg on' : 'sg'} onClick={() => onChange(o)}>
          {o}
        </button>
      ))}
    </div>
  );
}

export function Toggle({ on, onChange, label }: { on: boolean; onChange: (v: boolean) => void; label: string }) {
  return (
    <button className={on ? 'tg on' : 'tg'} role="switch" aria-checked={on} aria-label={label} onClick={() => onChange(!on)}>
      <span />
    </button>
  );
}

export function Chips<T extends string>({ options, value, onChange }: { options: readonly T[]; value: NoInfer<T>; onChange: (t: NoInfer<T>) => void }) {
  return (
    <div className="row wrap" style={{ gap: 6 }}>
      {options.map((o) => (
        <button key={o} className={o === value ? 'chip on' : 'chip'} onClick={() => onChange(o)}>
          {o}
        </button>
      ))}
    </div>
  );
}

export function Empty({ title, sub, children }: { title: string; sub?: string; children?: ReactNode }) {
  return (
    <div className="card" style={{ alignItems: 'center', textAlign: 'center', padding: 32 }}>
      <span className="av" style={{ width: 52, height: 52, borderRadius: 16 }}>
        <Icon n="search" s={24} />
      </span>
      <b>{title}</b>
      {sub && <span className="sub">{sub}</span>}
      {children}
    </div>
  );
}

export function Bars({ values, labels, height = 180 }: { values: number[]; labels?: [string, string]; height?: number }) {
  const max = Math.max(1, ...values);
  return (
    <>
      <div className="bars" style={{ height }}>
        {values.map((v, i) => (
          <div key={i} className={i === values.length - 1 ? 'bar hi' : 'bar'} style={{ height: `${Math.max(2, (v / max) * 100)}%` }} title={v.toLocaleString('en-US')} />
        ))}
      </div>
      {labels && (
        <div className="row sb mu" style={{ fontSize: 11.5, fontWeight: 700 }}>
          <span>{labels[0]}</span>
          <span>{labels[1]}</span>
        </div>
      )}
    </>
  );
}

/** Animated number that counts up to its value. */
export function CountUp({ value, format }: { value: number; format: (n: number) => string }) {
  const [shown, setShown] = useState(0);
  const from = useRef(0);
  useEffect(() => {
    const start = performance.now();
    const a = from.current;
    let raf = 0;
    const step = (t: number) => {
      const p = Math.min(1, (t - start) / 800);
      const v = a + (value - a) * (1 - Math.pow(1 - p, 3));
      setShown(v);
      if (p < 1) raf = requestAnimationFrame(step);
      else from.current = value;
    };
    raf = requestAnimationFrame(step);
    return () => cancelAnimationFrame(raf);
  }, [value]);
  return <>{format(shown)}</>;
}

/** Simple map of Pakistan used for terminal clusters and pins. */
export const PK_OUTLINE =
  '20,258 130,252 150,284 176,286 200,276 222,272 210,246 202,228 192,214 212,202 238,200 258,180 268,162 292,138 292,110 308,104 280,96 286,70 340,48 314,22 290,20 250,24 224,38 232,58 218,80 198,80 200,100 186,122 160,128 138,134 128,150 126,162 80,170 50,172 18,164 36,188 56,214 64,228 32,240';

export const CITY_XY: Record<string, [number, number]> = {
  Lahore: [287, 129],
  Karachi: [140, 263],
  Islamabad: [261, 86],
  Rawalpindi: [255, 92],
  Faisalabad: [262, 132],
  Peshawar: [230, 80],
  Multan: [230, 156],
  Quetta: [140, 156],
  Hyderabad: [160, 250],
  Sialkot: [285, 112],
};

export function Logo({ sub }: { sub?: string }) {
  return (
    <span className="row" style={{ gap: 10 }}>
      <span style={{ width: 34, height: 34, borderRadius: 10, background: 'var(--pr)', color: 'var(--ac)', display: 'inline-flex', alignItems: 'center', justifyContent: 'center' }}>
        <Icon n="thumb" s={21} />
      </span>
      <span style={{ fontWeight: 800, fontSize: 17 }}>
        BPay {sub && <span className="mu" style={{ fontWeight: 700 }}>{sub}</span>}
      </span>
    </span>
  );
}
