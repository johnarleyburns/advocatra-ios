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

`marketing/app-details.json` holds the owner's answers of 2026-12-29: category, copyright, content rights, age rating, countries and
the notes for App Review. `gh workflow run app-store -f action=details -f confirm=UPDATE` writes them and chooses the newest build.

It also makes the app free and sets up the tip, and `apply` or `apply-screenshots` adds its picture for App Review.
The first in-app purchase has to be attached to the version by hand before it is submitted, and it needs the Paid Apps agreement.

On the day of release: replace "Coming to the App Store, free" on the website with a link to https://apps.apple.com/us/app/id6840068055, and
take the note beside that link out of the main README.

By hand: the phone number for App Review (never in this public repository), the App Privacy answers and the trader status.

## Website

https://johnarleyburns.github.io/advocatra-ios/ needs **Settings > Pages > Source: GitHub Actions**, once.
