/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    "./pages/**/*.{js,ts,jsx,tsx,mdx}",
    "./components/**/*.{js,ts,jsx,tsx,mdx}",
    "./app/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: {
    extend: {
      colors: {
        emerald: {
          50: '#e6f4ed',
          100: '#c2e5d4',
          500: '#159B70',
          600: '#0F7A57',
          700: '#0D5C3E',
          900: '#062E1F',
        },
        obsidian: {
          900: '#090D0A',
          800: '#111814',
          700: '#1A241E',
        }
      },
    },
  },
  plugins: [],
};
