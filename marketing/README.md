<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# App Store listing, screenshots and website

English (US) only.

| What | Where |
| --- | --- |
| Name, subtitle, description, keywords, links | `marketing/en-US.json` |
| Demo practice in the screenshots | `AdvocatraCore/Demo/`, `Advocatra/Demo/` (Debug builds only) |
| Capture | `scripts/generate-app-store-screenshots.sh` |
| Check, inspect and publish | `scripts/app_store_listing.rb` |
| Workflow for all of it | `app-store` (`.github/workflows/app-store-screenshots.yml`) |
| Website | `site/`, published by `website.yml` when it changes on `main` |

Every person, company, number and signature in the demo practice is invented. It uses throwaway files
in a temporary folder and never touches real ones. Its day is always March 8, 2027.

## Screenshots

Three sizes: iPhone 6.3-inch, iPhone 6.9-inch and iPad 13-inch, which App Store Connect asks for because
the app also runs on iPad. Each has every demo screen in light and dark. The store gets ten for each size: eight
light and two dark, listed in `SCREENS` and `DARK_SCREENS`.

The iPad sideways and the iPad mini are captured too (`ipad-layouts`), only to look at the layout. The store does not get those.

A pull request that changes the demo practice captures them again. To do it by hand:

```sh
gh workflow run app-store -f action=screenshots
```

To see one screen in Xcode, add the launch argument `-AdvocatraDemo roadmap` to a Debug run.

## Publishing the listing

This changes App Store Connect, so only the owner starts it. It needs a version there that can be edited.
`apply` replaces the text and the screenshots. Nothing here ever submits for review.

```sh
gh workflow run app-store -f action=inspect
gh workflow run app-store -f action=text -f confirm=UPDATE   # no screenshots
gh workflow run app-store -f action=apply -f run_id=RUN -f confirm=UPDATE
gh workflow run app-store -f action=apply-screenshots -f run_id=RUN -f confirm=UPDATE   # no text
```

`RUN` is the number of the run that made the screenshots. GitHub deletes them after a while; then
capture again.

## Set by hand in App Store Connect

Suggestions, for the owner to decide:

- **Category:** Business. Second: Productivity.
- **Privacy label:** for the owner to decide before release. We receive nothing, but a person can connect an
  assistant with a key of their own, and Apple also asks about data that goes to others.
- **Copyright:** 2026 Parso Consulting.
- **Price:** open.
- **Notes for App Review:** "Advocatra has no account and no server. The assistant is optional and needs the person's own API key. The device needs a passcode. On first launch, tap Start.
  Then tap + to add a client. The app prepares IRS Forms 2848 and 8821 as
  PDFs and never submits anything. It is not affiliated with the IRS; the forms are the official ones from
  irs.gov."

## Website

https://johnarleyburns.github.io/advocatra-ios/ needs **Settings > Pages > Source: GitHub Actions**, once.
