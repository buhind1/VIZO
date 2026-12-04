# VIZO — working agreement for Claude

The owner (non-technical, Arabic-speaking) agreed on 2026-12-04 to the
"middle way" for approvals. Talk to the owner in Gulf-friendly Arabic.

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
- **Hosted Supabase:** asked the owner (2026-12-04) to create a free project
  and send the Project URL + publishable key. Until then the app runs on the
  in-memory demo backend (code 123456). When received: add them as GitHub
  Actions secrets for the preview build, apply migrations, and set the
  6-digit email template (supabase/templates/otp_code.html) in the dashboard.
- **Verification policy:** photographers are public when published unless an
  admin rejects them. Whether to require approval before going public is the
  owner's call (ask before Phase 5 admin work).

## Project basics

See `docs/architecture.md` for the stack, decisions and phases, and
`README.md` for setup. Brand: warm direction, palette C9 (charcoal
`#2B2B2E`, orange `#FF8A3D`, off-white `#FAF7F2`), Alexandria font.
