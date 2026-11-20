export type MerchantStatus = 'Active' | 'Pending' | 'Suspended' | 'Rejected' | 'Approved — awaiting device';

export interface Merchant {
  id: string;
  name: string;
  city: string;
  area: string;
  cat: string;
  status: MerchantStatus;
  kyc: 'Full' | 'Basic';
  vol: number;
  risk: number;
  joined: string;
  owner: string;
  phone: string;
  plan: string;
  iban: string;
  dailyLimit: number;
  appId?: string;
  notes: Note[];
}

export interface Note {
  who: string;
  at: number;
  text: string;
}

export type AppStatus = 'Submitted' | 'In review' | 'More info' | 'Approved' | 'Rejected';

/** Stage index used by the merchant's status tracker. */
export const STAGES = ['Submitted', 'Under review', 'Verification visit', 'Approved', 'Device shipped', 'Activated'] as const;

export interface Application {
  id: string;
  shop: string;
  owner: string;
  phone: string;
  cnic: string;
  email: string;
  issue: string;
  dob: string;
  city: string;
  area: string;
  addr: string;
  cat: string;
  btype: string;
  ntn: string;
  years: string;
  sales: string;
  open: string;
  close: string;
  pin: { x: number; y: number };
  bank: string;
  iban: string;
  title: string;
  plan: string;
  qty: number;
  own: 'Rent' | 'Buy';
  agent: boolean;
  delivery: string;
  submittedAt: number;
  assignee: string;
  status: AppStatus;
  stage: number;
  faceMatch: number;
  moreInfo?: { items: string[]; message: string; at: number };
  rejectReason?: string;
  visit?: string;
  merchantId?: string;
  terminalId?: string;
  activationCode?: string;
  courier?: string;
  dispatchStage?: number; // 0 Packed, 1 Shipped, 2 Delivered, 3 Activated
  history: { at: number; text: string }[];
  reviewNotes: Note[];
}

export type TermStatus = 'Online' | 'Offline' | 'Locked' | 'In warehouse' | 'In transit';

export interface Terminal {
  id: string;
  serial: string;
  model: string;
  merchant: string;
  mid: string;
  status: TermStatus;
  bat: number;
  sig: number;
  ver: string;
  sensor: 'OK' | 'Warning';
  paper: 'OK' | 'Low';
  seen: string;
  city: string;
  location: { at: number; text: string }[];
  /** Courier dispatch to a merchant: 0 Packed, 1 Shipped, 2 Delivered, 3 Activated. */
  dispatch?: { stage: number; code: string; courier: string; at: number[] };
}

export interface Customer {
  id: string;
  name: string;
  phone: string;
  cnic: string;
  city: string;
  kyc: 'Level 1' | 'Level 2';
  thumb: 'Active' | 'Frozen' | 'Not enrolled';
  fingers: number;
  limit: number;
  bal: number;
  pot: number;
  banks: string;
  devices: string;
  joined: string;
  blocked: boolean;
  notes: Note[];
}

export type TxStatus = 'Success' | 'Failed' | 'Blocked' | 'Refunded' | 'Reversed' | 'Flagged';

export interface Txn {
  ref: string;
  at: number;
  custId: string;
  cust: string;
  merchant: string;
  mid: string;
  term: string;
  method: 'Thumb Pay' | 'Thumb + PIN' | 'QR' | 'Cash withdrawal' | 'Cash deposit';
  amt: number;
  status: TxStatus;
  reason?: string;
  city: string;
  risk: number;
  nadraMs: number;
}

export interface Alert {
  id: string;
  sev: 'Critical' | 'High' | 'Medium' | 'Low';
  type: string;
  text: string;
  entity: string;
  at: number;
  status: 'Open' | 'Investigating' | 'Resolved';
  owner: string;
}

export interface Case {
  id: string;
  title: string;
  entity: string;
  sev: Alert['sev'];
  owner: string;
  status: 'Investigating' | 'Pending action' | 'Resolved';
  opened: number;
  tx?: string;
  outcome?: string;
  notes: Note[];
}

export interface Rule {
  id: string;
  name: string;
  cond: string;
  act: string;
  on: boolean;
  hits: number;
}

export interface Plan {
  id: string;
  name: string;
  mdr: number;
  qr: number;
  rent: number;
}

export interface Ticket {
  id: string;
  from: string;
  kind: 'Customer' | 'Merchant';
  cat: string;
  pri: 'High' | 'Medium' | 'Low';
  st: 'Open' | 'Waiting' | 'Resolved';
  sub: string;
  msgs: { who: string; text: string; internal: boolean; at: number }[];
}

export interface AuditEntry {
  who: string;
  role: string;
  action: string;
  reason: string;
  at: number;
}

export interface Settlement {
  id: string;
  date: string;
  merchants: number;
  amt: number;
  st: 'Pending' | 'Processing' | 'Paid' | 'Failed';
}

export interface Payout {
  id: string;
  merchant: string;
  amt: number;
  why: string;
  st: 'Failed' | 'Paid';
}

export interface Unmatched {
  id: string;
  ref: string;
  src: string;
  amt: number;
  note: string;
}

export interface State {
  version: number;
  counter: number;
  admin: { authed: boolean; expired: boolean; user: string; role: string };
  liveFeed: boolean;
  merchants: Merchant[];
  applications: Application[];
  myApplicationId: string | null;
  draft: Partial<Application> | null;
  terminals: Terminal[];
  customers: Customer[];
  txns: Txn[];
  alerts: Alert[];
  cases: Case[];
  rules: Rule[];
  blocklist: { Devices: string[]; CNICs: string[]; IBANs: string[] };
  settlements: Settlement[];
  payouts: Payout[];
  unmatched: Unmatched[];
  plans: Plan[];
  agentCommission: { withdrawal: number; deposit: number };
  tickets: Ticket[];
  audit: AuditEntry[];
  limits: { pin: number; cap: number; pending?: { pin: number; cap: number; by: string; at: number } };
  templates: Record<string, string>;
  perms: Record<string, boolean>;
  dark: boolean;
}
