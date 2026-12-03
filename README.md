# Atelier Market

A premium, editorial multi-vendor marketplace for vintage camera, lens, broadcast and darkroom equipment.

## Quick start

```bash
npm install
npm run dev
```

Open http://localhost:5173.

## Current build

This first implementation is a fully navigable, responsive marketplace prototype with persistent browser storage and seeded catalog data. It includes storefront discovery, search and filters, product details, cart, simulated checkout, buyer account, seller workspace and owner console.

**Demo mode:** sign-in uses a local one-time-code demonstration (code shown in the UI); checkout is simulated and never charges a card. Data is stored in the current browser using localStorage. No real payments, email delivery, or server-side identity are connected.

## Production integration

The product specification calls for a relational database, row-level security and email OTP. The UI is intentionally usable without paid services; before public launch, connect a managed Postgres/auth provider, implement the supplied authorization rules server-side, and replace local demo persistence. Never treat client-side role checks or localStorage as production security.

## Scripts

- `npm run dev` — local development
- `npm run build` — production build
- `npm run preview` — preview production build
- `npm run typecheck` — TypeScript validation

## Stack

React 18, TypeScript, Vite, Tailwind CSS, React Router, Lucide, Recharts.
