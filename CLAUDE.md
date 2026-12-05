# VIZO — working agreement for Claude

The owner (non-technical, Arabic-speaking) agreed on 2026-12-04 to the
"middle way" for approvals. Talk to the owner in Gulf-friendly Arabic.

**App wording (owner's rule, 2026-12-05):** every Arabic text inside the app
is written in clear Modern Standard Arabic (الفصحى), professional in tone,
even when the owner phrases a request in dialect. Rewrite his wording into
Fusha; only the chat with the owner stays in Gulf Arabic.

## Merge without asking (after CI is green)

Work on a branch, open a PR, wait for **CI** and **Web preview** to pass, then
merge it yourself. The live preview (https://buhind1.github.io/VIZO/) updates
a few minutes after the merge. Then send the owner a short Arabic summary of
what changed and remind them to check the preview.

This covers everyday work: UI and screens, design and copy, translations,
bug fixes, tests, docs, refactors, and new database tables or columns while
there are no real users yet.

## Ask the owner first, and wait for a clear yes

- Anything about money: payments, payment gateway, commissions, refunds,
  payouts, prices charged by the platform.
- Database changes once real users exist (anything that could lose or alter
  their data), and any destructive migration at any time.
- Releasing to the App Store or Google Play, or anything that is public
  beyond the preview link.
- Deleting features, files, branches or data; changing core behaviour
  (e.g. how booking works); changing the tech stack or adding paid services.
- Anything that needs the owner's accounts, money or legal details.

If CI fails, do not merge: fix it first.

## Open reminders

- **Commission rate is still undecided.** Remind the owner and get a decision
  before starting Phase 4 (payments).
- **Tap Payments:** the owner should confirm marketplace eligibility with Tap.
- **Offers/discounts:** who pays for a discount (photographer or platform) is
  a money decision; settle it with the commission before Phase 4.
- **Hosted Supabase:** project ref `rebbrgvsvcroquwnthrq`
  (https://rebbrgvsvcroquwnthrq.supabase.co), project name vizo-app, region Mumbai
  (recreated 2026-12-04; the first project `nfqhwspaymzrtcpufvep` landed in
  Sydney and is to be deleted by the owner). Publishable key (public, safe
  to ship): `sb_publishable_HNS9ZJaHQ3FyuAZRpCEcVQ_cDFyO_Mi`. Migrations and
  the 6-digit email template are deployed by `.github/workflows/deploy-database.yml`
  using repository secrets SUPABASE_ACCESS_TOKEN and SUPABASE_DB_PASSWORD
  (added by the owner; never ask for them in chat).
- **Supabase access token expires about 2027-03-04** (created 2026-12-04,
  90 days, project vizo-app only; scopes: project settings + API keys read,
  auth config + database + database config read/write). Remind the owner
  two weeks before to create a new one with the same scopes and replace the
  SUPABASE_ACCESS_TOKEN secret. A scheduled reminder is set for 2027-02-18.
- **Email sending:** Supabase only lets templates be edited with custom
  SMTP, and its default sender is heavily limited. For testing, "Confirm
  email" is OFF (sign-up signs in directly; the app handles both cases).
  Before launch: the owner needs a domain (none yet, 2026-12-05) and an email
  service (e.g. Resend/Brevo) → set SMTP, turn "Confirm email" back on, and
  set the Confirm signup / Reset password / Magic link templates to the
  6-digit code (`{{ .Token }}`, see supabase/templates/otp_code.html).
  Password reset by code also depends on this.
- **Social sign-in:** buttons exist; enable per provider via
  `SOCIAL_PROVIDERS` in apps/mobile/env/preview.json once configured in
  Supabase. Apple needs an Apple Developer account ($99/yr) — awaiting the
  owner's yes. Google needs a Google Cloud OAuth client (free).
- **Web preview** runs on the hosted database (env/preview.json).
- **Verification policy:** photographers are public when published unless an
  admin rejects them. Whether to require approval before going public is the
  owner's call (ask before Phase 5 admin work).

## Project basics

See `docs/architecture.md` for the stack, decisions and phases, and
`README.md` for setup. Brand: warm direction, palette C9 (charcoal
`#2B2B2E`, orange `#FF8A3D`, off-white `#FAF7F2`), Alexandria font.
