'use client';

import { useState } from 'react';
import Icon from '@/components/Icon';

export default function HelpChat({ step }: { step: string }) {
  const [open, setOpen] = useState(false);
  const [msgs, setMsgs] = useState([{ me: false, text: 'Hi! I am Zara from BPay. Stuck on any step? Ask me here.' }]);
  const [text, setText] = useState('');
  const send = () => {
    const t = text.trim();
    if (!t) return;
    setMsgs((m) => [...m, { me: true, text: t }]);
    setText('');
    setTimeout(
      () =>
        setMsgs((m) => [
          ...m,
          { me: false, text: `Good question! On "${step}", make sure every detail matches your CNIC exactly. Photos should be in daylight with no glare. Need a call? Dial 021 111 227 729.` },
        ]),
      1100,
    );
  };
  return (
    <>
      <button className="fab" style={{ right: 16, bottom: 16, width: 56, height: 56, borderRadius: 99, background: 'var(--pr)', color: 'var(--onpr)' }} onClick={() => setOpen(!open)} aria-label="Help chat">
        <Icon n={open ? 'close' : 'chat'} s={24} />
      </button>
      {open && (
        <div className="panel">
          <div className="row sb">
            <b>Help from BPay</b>
            <span className="pill p-ok">Online</span>
          </div>
          <div className="col" style={{ gap: 8, maxHeight: 260, overflowY: 'auto' }}>
            {msgs.map((m, i) => (
              <div
                key={i}
                style={{
                  maxWidth: '85%',
                  padding: '10px 12px',
                  fontSize: 13.5,
                  lineHeight: 1.45,
                  alignSelf: m.me ? 'flex-end' : 'flex-start',
                  background: m.me ? 'var(--pr)' : 'var(--sf2)',
                  color: m.me ? 'var(--onpr)' : 'var(--tx)',
                  borderRadius: m.me ? '16px 16px 4px 16px' : '16px 16px 16px 4px',
                }}
              >
                {m.text}
              </div>
            ))}
          </div>
          <div className="row">
            <input className="in" style={{ height: 44 }} placeholder="Ask a question" value={text} onChange={(e) => setText(e.target.value)} onKeyDown={(e) => e.key === 'Enter' && send()} aria-label="Message" />
            <button className="btn sm b-pr" style={{ height: 44 }} onClick={send}>
              Send
            </button>
          </div>
        </div>
      )}
    </>
  );
}
