# VIZO — Architecture & decisions

VIZO is a marketplace for booking professional photographers across the UAE
(similar in spirit to Booking.com). This document records the agreed
architecture and the product decisions that shape it.

## Stack

| Layer | Choice |
|---|---|
| Mobile app (iOS + Android) | Flutter 3.50 / Dart 3.14, `material_ui` |
| Admin dashboard | Flutter Web, same repository |
| State management | Riverpod 3 |
| Navigation | go_router |
| Backend | Supabase: Postgres + RLS, Auth, Storage, Edge Functions, Realtime |
| Payments | Tap Payments (Marketplace / split payments) — to be confirmed with Tap |
| Push notifications | Firebase Cloud Messaging |
| CI | GitHub Actions |

## Repository layout

```
apps/mobile        client + photographer app (one app, role-based UI)
apps/admin         internal admin dashboard (Flutter Web)
packages/vizo_core shared models, config and contracts (plain Dart)
packages/vizo_ui   design system: colours, spacing, theme, RTL-aware widgets
supabase/          migrations, database tests, Edge Functions, config
docs/              this file and future design notes
```

Inside each app, code is organised **feature-first**:
`lib/features/<feature>/{data, application, presentation}`.

## Core rules

1. **Server is the source of truth for money and bookings.** The app never
   sets prices, booking status or payment status directly; those changes go
   through Postgres functions or Edge Functions.
2. **Row Level Security on every table.** Users can only read and change what
   belongs to them. Roles cannot be self-assigned (`admin` never; `role` is not
   a writable column for users).
3. **No secrets in the app.** Only the Supabase URL and publishable key are
   shipped. Service-role and payment secrets live in Edge Function secrets.
4. **Money is stored as integers in fils** (`bigint`), never floating point.
5. **Times are stored in UTC** and displayed in the UAE time zone (Asia/Dubai).
6. **RTL first.** Arabic is the default language. Layout code uses directional
   APIs (`EdgeInsetsDirectional`, `start`/`end`) so English mirrors correctly.

## Product decisions

| Topic | Decision |
|---|---|
| Booking mode | **Each photographer chooses** in their settings: *instant* (confirmed and charged on payment) or *request* (card authorised, captured only when the photographer accepts within their response window). Photographers also set minimum notice, maximum advance window and buffer time between sessions. |
| Payment gateway | Tap Payments recommended (UAE Central Bank licence, marketplace split payments and payouts). PayTabs is the fallback. Payment code sits behind an interface so the provider can be swapped. **Action:** confirm marketplace eligibility with Tap sales. |
| Commission | **Deferred.** The system will support a configurable default rate plus per-photographer overrides, snapshotted on each booking. The rate must be decided **before Phase 4 (payments)**. |
| Admin dashboard | Flutter Web in this repository, sharing `vizo_core` and `vizo_ui`. |
| Visual identity | **Warm direction, palette C9**: charcoal `#2B2B2E` + orange `#FF8A3D` on warm off-white `#FAF7F2`; Alexandria typeface (Arabic + Latin, bundled); logo "viz" + sun-and-lens "o"; generous rounded corners. Tokens live in `packages/vizo_ui`. Explorations: https://claude.ai/artifact/VYoqe1XLaJo1vJW8FK57kA |
| Coverage | All seven emirates at launch. Photographers choose which emirates they serve, with an optional travel fee per emirate. |

## Availability and booking conflicts

Approved design (2026-12-05): a photographer works alone or with a team, and
**each photographer in the team takes one booking a day**, so a day's
capacity equals `team_size`. The calendar shows, for every day, the number of
photographers still free, in colour: green (whole team free), orange (some
booked), red (one left), charcoal ✖ (full), grey lock (closed by the
photographer). Clients see the same numbers; a closed day looks the same as a
full one ("unavailable"), and clients never see other clients' names.

- `photographer_profiles.team_size` (1–50) and `specialty_category_id`
  (a badge on the profile; packages may still be in any category).
- `photographer_closed_days`: private to the photographer.
- Recurring holidays: `holiday_mode` ('weekly' | 'monthly') and
  `holiday_days` (0 = Sunday … 6 for weekly, 1–31 for monthly). Shown with a
  sun in the owner's calendar and as unavailable to clients.
- `photographer_availability(id, from, to)`: per-day capacity and free count
  (≤ 63 days); hides closed days and days beyond the booking window from
  others. Bookings will be subtracted here when the bookings table arrives.
- Double booking will be prevented in the database: a booking may only be
  created while `available > 0` for that day, checked inside one transaction
  with a row lock on the photographer.

## Photographer page and work

Approved design (2026-12-18): the photographer's page is **R6** (work through
a large lens, small lenses to switch it, and "All" for everything), the work
page is **S1** (grid with an All / Photos / Videos filter), and a photo or
clip opens in a full-screen viewer. Designs are on the canvas linked above,
page "R6 المعتمد + صفحة الأعمال".

- Clips are `portfolio_items` rows with `media_type = 'video'` and a
  `duration_seconds`; files live in the public `portfolio-videos` bucket.
- Limits: 5 clips per photographer (app), 60 seconds (database) and 50 MB
  (bucket). Clips are served from Supabase Storage as uploaded, without
  transcoding; heavy viewing may need a larger Supabase plan or a video
  service (owner decision).

## Phases

| Phase | Scope |
|---|---|
| 0 — Foundation ✅ | Monorepo, Supabase foundation (profiles, roles, emirates, categories, RLS), design system, Arabic/English + RTL, settings, CI |
| 1 — Accounts & photographers ✅ | Email-code sign-in, role onboarding, account page (edit, sign out, delete), photographer dashboard (profile, categories, service areas + travel fees, booking settings, packages), portfolio upload, public photographer page. **Pending owner accounts:** phone OTP (paid SMS provider), Apple and Google sign-in (developer accounts), hosted Supabase project. |
| 2 — Discovery | ✅ Explore as a full-screen feed of work (design P1, fair shuffle), a separate search page with suggestions, results with filters (type, emirates, date, price, instant, order), favourites. The explore feed shows photos only. Home lists real featured and top-rated photographers. Deferred: videos in the feed, distance filter (needs location permission), offers (money decision). |
| 3 — Booking | ✅ team size, specialty, closed days, recurring holidays, advanced settings (K1), availability calendar (owner and client). Next: bookings table, client booking flow, instant/request flows, conflict prevention, notifications |
| 4 — Payments | Tap integration, split payments, refunds & cancellation policy, ledger. *Requires commission decision.* |
| 5 — Reviews & admin | Reviews and replies, admin dashboard (verification, bookings, disputes, commission, reports) |
| 6 — Launch | Testing, performance, privacy policy & terms, closed beta, App Store / Google Play release |
