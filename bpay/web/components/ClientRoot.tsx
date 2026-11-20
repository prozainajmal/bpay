'use client';

import { ReactNode, useEffect, useState } from 'react';
import { useStore } from '@/lib/store';
import { UIProvider } from './ui';

/**
 * Everything runs in the browser (data lives in localStorage), so we render
 * after mount to avoid server/client mismatches.
 */
export default function ClientRoot({ children }: { children: ReactNode }) {
  const [ready, setReady] = useState(false);
  const s = useStore();
  useEffect(() => setReady(true), []);
  useEffect(() => {
    document.documentElement.dataset.theme = s.dark ? 'dark' : 'light';
  }, [s.dark]);
  if (!ready) return null;
  return <UIProvider>{children}</UIProvider>;
}
