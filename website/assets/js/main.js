document.addEventListener('DOMContentLoaded', () => {
  console.log('BillShield Premium Web Client Initialized');
});

function billShieldApp() {
  return {
    mobileMenuOpen: false,
    disco: 'IESCO',
    units: 185,
    peakUnits: 25,
    hasSolar: false,
    activeTab: 'dashboard',
    getBaseRate() {
      const isProt = this.units <= 200;
      if (isProt) {
        return this.units <= 100 ? 7.74 : 10.06;
      } else {
        if (this.units <= 100) return 22.10;
        if (this.units <= 200) return 25.30;
        if (this.units <= 300) return 28.10;
        if (this.units <= 400) return 31.50;
        if (this.units <= 700) return 35.20;
        return 42.00;
      }
    },
    calculateTotal() {
      const rate = this.getBaseRate();
      const energy = this.units * rate;
      const peak = this.peakUnits * 48.00;
      const tax = (energy + peak) * 0.18;
      const solar = this.hasSolar ? 150 * 8.13 : 0;
      return Math.max(0, Math.round(energy + peak + tax - solar));
    }
  }
}
