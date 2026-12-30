<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Advocatra for iPhone

Client and case files for a solo tax practice, kept on your iPhone and iPad. For enrolled agents, CPAs and tax
attorneys who prepare returns, represent taxpayers before the IRS, or both.

**[Website](https://johnarleyburns.github.io/advocatra-ios/)** ·
**[App Store](https://apps.apple.com/us/app/id6840068055)** (opens once Apple has approved the first version) ·
**[Support](https://johnarleyburns.github.io/advocatra-ios/support.html)** ·
**[Report a problem](https://github.com/johnarleyburns/advocatra-ios/issues/new/choose)** ·
**[Privacy](https://johnarleyburns.github.io/advocatra-ios/privacy.html)**

<p>
<img src="site/assets/iphone-home.webp" width="24%" alt="Front page with the roadmap, deadlines and clients">
<img src="site/assets/iphone-roadmap.webp" width="24%" alt="Every client at a stop of the roadmap">
<img src="site/assets/iphone-form.webp" width="24%" alt="A signed Form 2848 for an invented client">
<img src="site/assets/iphone-dark-roadmap.webp" width="24%" alt="The roadmap in dark mode">
</p>

The practice in the pictures is invented.

- Free, with every feature. An optional tip unlocks nothing.
- Files stay on the device, encrypted by iOS. No account, no server, no analytics.
- It never files or sends anything. You prepare forms here, then file or mail them yourself.

## Status

The first version is being prepared for the App Store. The order of work is in [`docs/PLAN.md`](docs/PLAN.md).

- Rules for people and agents: [`CLAUDE.md`](CLAUDE.md)
- How it is built: [`docs/architecture/TECHNICAL-DESIGN.md`](docs/architecture/TECHNICAL-DESIGN.md)
- Contributions: [`CONTRIBUTING.md`](CONTRIBUTING.md), [`CLA.md`](CLA.md)

## Development

```sh
swift test -Xswiftc -warnings-as-errors   # AdvocatraCore on Linux; all packages on a Mac
xcodegen generate                         # the app needs Xcode 27 and XcodeGen
```

## Who makes it

John Arley Burns, EA, enrolled to practice before the Internal Revenue Service. Texas. Questions: info@parso.guru, without client data.

## Licence

AGPL-3.0-only. See [`LICENSE`](LICENSE).
