'use client';
import { useState } from 'react';
import { ShieldCheck, Download, Calculator } from 'lucide-react';

export default function Home() {
  const [disco, setDisco] = useState('IESCO');
  const [units, setUnits] = useState(185);
  const isProtected = units <= 200;
  const baseRate = isProtected ? (units <= 100 ? 7.74 : 10.06) : (units <= 100 ? 22.10 : 28.10);
  const total = Math.max(0, units * baseRate * 1.18);

  return (
    <div className="min-h-screen bg-[#090D0A] text-gray-100 flex flex-col font-sans">
      <div className="bg-[#0D5C3E] text-emerald-100 text-xs py-2 text-center font-medium">
        Academic Capstone • Riphah International University (Sharjeel Khan, SAP 53099, BSSE5-2)
      </div>
      <header className="sticky top-0 z-50 bg-[#090D0A]/90 backdrop-blur-md border-b border-emerald-900/30">
        <div className="max-w-7xl mx-auto px-6 h-20 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-xl bg-gradient-to-br from-[#159B70] to-[#0D5C3E] flex items-center justify-center">
              <ShieldCheck className="w-6 h-6 text-white" />
            </div>
            <span className="font-bold text-xl text-white">Bill<span className="text-[#159B70]">Shield</span></span>
          </div>
          <a href="/downloads/billshield-v1.0.0.apk" className="bg-[#159B70] hover:bg-[#0F7A57] text-white px-5 py-2.5 rounded-xl text-sm font-semibold flex items-center gap-2">
            <Download className="w-4 h-4" /> Download APK (67.8 MB)
          </a>
        </div>
      </header>
      <main className="flex-1">
        <section className="py-20 text-center px-4">
          <div className="max-w-4xl mx-auto space-y-6">
            <span className="px-4 py-1.5 rounded-full bg-emerald-950 border border-emerald-800 text-emerald-300 text-xs">NEPRA 2026 Compliant • 10 DISCOs</span>
            <h1 className="text-4xl sm:text-6xl font-extrabold text-white">Master Your Electricity Bills Across <span className="text-[#159B70]">Pakistan</span></h1>
            <p className="text-gray-300 text-lg">Forecast utility expenses, track protected slabs, and simulate solar net-metering offline.</p>
            <div className="pt-4">
              <a href="/downloads/billshield-v1.0.0.apk" className="inline-flex items-center gap-3 bg-[#159B70] hover:bg-[#0F7A57] text-white px-8 py-4 rounded-2xl font-bold text-lg shadow-xl">
                <Download className="w-5 h-5" /> Download Android APK (67.8 MB)
              </a>
            </div>
          </div>
        </section>
        <section id="simulator" className="py-16 bg-[#062E1F]/20 border-y border-emerald-900/30 px-4">
          <div className="max-w-5xl mx-auto grid grid-cols-1 md:grid-cols-2 gap-8">
            <div className="bg-[#111814] p-8 rounded-3xl border border-emerald-900/50 space-y-6">
              <h3 className="text-xl font-bold text-white flex items-center gap-2"><Calculator className="w-5 h-5 text-[#159B70]" /> Live Simulator</h3>
              <div>
                <label className="text-sm text-gray-300 block mb-2">DISCO</label>
                <select value={disco} onChange={(e) => setDisco(e.target.value)} className="w-full bg-[#090D0A] border border-emerald-900/60 rounded-xl px-4 py-3 text-white">
                  <option value="IESCO">IESCO (Islamabad)</option>
                  <option value="LESCO">LESCO (Lahore)</option>
                  <option value="KE">K-Electric (Karachi)</option>
                  <option value="FESCO">FESCO (Faisalabad)</option>
                </select>
              </div>
              <div>
                <label className="text-sm text-gray-300 block mb-2">Monthly Units ({units} kWh)</label>
                <input type="range" min="50" max="600" value={units} onChange={(e) => setUnits(Number(e.target.value))} className="w-full accent-[#159B70]" />
              </div>
            </div>
            <div className="bg-[#111814] p-8 rounded-3xl border border-emerald-500/30 space-y-6 flex flex-col justify-between">
              <div>
                <h3 className="text-xl font-bold text-white mb-4">Estimated Summary</h3>
                <div className="space-y-3 text-sm">
                  <div className="flex justify-between py-2 border-b border-gray-800"><span className="text-gray-400">DISCO:</span><span className="text-white">{disco}</span></div>
                  <div className="flex justify-between py-2 border-b border-gray-800"><span className="text-gray-400">Status:</span><span className={isProtected ? 'text-emerald-400' : 'text-amber-400'}>{isProtected ? 'Protected' : 'Unprotected'}</span></div>
                </div>
              </div>
              <div className="p-4 bg-emerald-950/40 rounded-2xl border border-emerald-800 flex items-center justify-between">
                <div><p className="text-xs text-gray-400 uppercase">Total Payable</p><p className="text-3xl font-extrabold text-white mt-1">Rs. {total.toLocaleString(undefined, {maximumFractionDigits: 0})}</p></div>
                <span className="text-xs text-emerald-400 font-semibold">NEPRA 2026</span>
              </div>
            </div>
          </div>
        </section>
      </main>
      <footer className="bg-[#062E1F]/60 border-t border-emerald-900/40 py-8 text-center text-sm text-gray-400">
        © 2026 BillShield. Developed by Sharjeel Khan (SAP 53099, BSSE5-2) • Riphah International University.
      </footer>
    </div>
  );
}
