<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Advocatra for iPhone

Client and case files for a solo tax practice, kept on your iPhone. For enrolled agents, CPAs and tax
attorneys who prepare returns, represent taxpayers before the IRS, or both.

- Files stay on the phone, encrypted by iOS. No account, no server, no analytics.
- It never files or sends anything. You prepare forms here, then file or mail them yourself.

## Status

Not released. The order of work is in [`docs/PLAN.md`](docs/PLAN.md).

- Rules for people and agents: [`CLAUDE.md`](CLAUDE.md)
- How it is built: [`docs/architecture/TECHNICAL-DESIGN.md`](docs/architecture/TECHNICAL-DESIGN.md)
- Contributions: [`CONTRIBUTING.md`](CONTRIBUTING.md), [`CLA.md`](CLA.md)

## Development

```sh
swift test -Xswiftc -warnings-as-errors   # AdvocatraCore on Linux; all packages on a Mac
xcodegen generate                         # the app needs Xcode 27 and XcodeGen
```

## Licence

AGPL-3.0-only. See [`LICENSE`](LICENSE).
