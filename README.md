# Atelier Market

A premium, editorial multi-vendor marketplace for vintage camera, lens, broadcast and darkroom equipment.

## Quick start

Use Node.js 22 or newer.

```bash
npm install
npm run dev
```

Open http://localhost:5173.

## Authentication modes

The app supports two modes:

- **Local demo mode:** if Supabase environment variables are absent, sign-in uses the visible demo code `246810`. Demo identity, listings, cart and orders are browser-local only. Demo role assignment is not secure and must never be used as production authorization.
- **Supabase mode:** configure `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` (copy `.env.example` to `.env.local`). The sign-in screen sends and verifies real email OTPs using Supabase Auth. The first account's owner role is assigned by the database trigger, not by browser code.

For numeric OTP emails, configure the Supabase email template to render `{{ .Token }}` (the default confirmation URL template sends a magic link instead). Add your local and deployed app URLs to Supabase Auth's allowed redirect/site URL configuration. Never put a Supabase secret/service-role key in a `VITE_*` variable.

## Database setup

The initial schema is in `supabase/migrations/0001_atelier_schema.sql`. It defines profiles, shops, categories, products, orders, cart/wishlist rows, reviews, platform settings, RLS policies and a server-side simulated-checkout function.

**The migration has not been applied to a hosted Atelier database.** No Atelier Supabase project is currently connected. Before public use, create or select a dedicated project, apply and test the migration, review Supabase security advisors, and configure Auth email delivery. Do not attach an unrelated project.

The SQL explicitly grants Data API table access because newer Supabase projects no longer automatically expose newly created public-schema tables. RLS remains required and must be reviewed alongside those grants.

## Current scope and limitations

The responsive storefront includes seeded listings, category/search/sort discovery, product details, cart, simulated checkout, buyer pages, seller workspace and owner console. Demo marketplace records still use localStorage; the current Supabase connection covers Auth/profile identity only. Seller fulfillment, reviews, category/user administration and persistent marketplace data still need database-backed UI workflows before production launch.

Checkout is simulated only. It never charges a card. No Stripe, Lob, paid payment processor or paid AI service is included.

## Scripts

- `npm run dev` — local development
- `npm run build` — production build
- `npm run preview` — preview production build
- `npm run typecheck` — TypeScript validation

## Stack

React 18, TypeScript, Vite, React Router, Supabase JavaScript SDK, Lucide, Recharts.
