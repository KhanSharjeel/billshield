import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'BillShield — Pakistani Electricity Bill Predictor & NEPRA Tariff Simulator',
  description: 'Forecast monthly utility expenses across 10 DISCOs, track protected slabs, simulate solar net-metering and household appliance loads under NEPRA regulations.',
  keywords: ['BillShield', 'NEPRA', 'DISCO', 'Electricity Bill Calculator', 'Pakistan', 'Solar Net Metering', 'Flutter'],
};

export default function RootLayer({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en" className="dark scroll-smooth">
      <body className="bg-[#090D0A] text-gray-100 antialiased selection:bg-[#159B70] selection:text-white">
        {children}
      </body>
    </html>
  );
}
