export const rs = (n: number) => `Rs ${Math.round(Math.abs(n)).toLocaleString('en-US')}`;
export const num = (n: number) => Math.round(n).toLocaleString('en-US');

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

export function time(ms: number) {
  const d = new Date(ms);
  const h = d.getHours() % 12 || 12;
  return `${h}:${String(d.getMinutes()).padStart(2, '0')} ${d.getHours() >= 12 ? 'PM' : 'AM'}`;
}

export function date(ms: number) {
  const d = new Date(ms);
  return `${d.getDate()} ${MONTHS[d.getMonth()]} ${d.getFullYear()}`;
}

/** 18 Nov 2026, 2:32 PM */
export const dateTime = (ms: number) => `${date(ms)}, ${time(ms)}`;

export function ago(ms: number) {
  const s = Math.round((Date.now() - ms) / 1000);
  if (s < 60) return 'Just now';
  if (s < 3600) return `${Math.floor(s / 60)} min ago`;
  if (s < 86400) return `${Math.floor(s / 3600)} h ago`;
  return date(ms);
}

export const parseAmount = (s: string) => parseInt(String(s).replace(/[^0-9]/g, ''), 10) || 0;

export const maskCnic = (c: string) => `${c.slice(0, 5)}-•••••••-${c.slice(-1)}`;
export const maskPhone = (p: string) => `${p.slice(0, 7)} •••••${p.slice(-2)}`;

export function slaText(submittedAt: number, status: string) {
  if (status === 'More info') return { text: 'Paused', cls: 'p-mu' };
  if (status === 'Approved' || status === 'Rejected') return { text: 'Closed', cls: 'p-mu' };
  const due = submittedAt + 8 * 3600000;
  const left = due - Date.now();
  if (left < 0) return { text: `Overdue ${Math.round(-left / 60000) > 90 ? Math.round(-left / 3600000) + 'h' : Math.round(-left / 60000) + 'm'}`, cls: 'p-er' };
  const h = Math.floor(left / 3600000);
  const m = Math.floor((left % 3600000) / 60000);
  return { text: `${h}h ${String(m).padStart(2, '0')}m left`, cls: h < 2 ? 'p-wa' : 'p-ok' };
}

export function downloadCsv(name: string, rows: (string | number)[][]) {
  const csv = rows.map((r) => r.map((c) => `"${String(c).replace(/"/g, '""')}"`).join(',')).join('\n');
  const url = URL.createObjectURL(new Blob([csv], { type: 'text/csv' }));
  const a = document.createElement('a');
  a.href = url;
  a.download = name;
  a.click();
  URL.revokeObjectURL(url);
}
