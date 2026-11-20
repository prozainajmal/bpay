import type { Metadata } from 'next';
import './globals.css';
import ClientRoot from '@/components/ClientRoot';

export const metadata: Metadata = {
  title: 'BPay',
  description: 'BPay Admin portal and BPay for Business.',
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" suppressHydrationWarning>
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700;800&display=swap" rel="stylesheet" />
      </head>
      <body>
        <ClientRoot>{children}</ClientRoot>
      </body>
    </html>
  );
}
