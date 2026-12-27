<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Advocatra: technical design

What is built and in what order is in [`../PLAN.md`](../PLAN.md). This file says how.

## Modules

| Module | Holds | Builds on |
| --- | --- | --- |
| `AdvocatraCore` | Records, roadmaps, deadlines, form contents, rules | Linux and Apple |
| `AdvocatraVault` | Encryption, files on disk, Keychain | Apple |
| `AdvocatraForms` | Blank IRS PDFs, drawing forms and letters | Apple |
| `AdvocatraViews` | The roadmap map, drawn by CI for a person to look at | Apple |
| `Advocatra` | SwiftUI screens and Apple adapters | iOS |

A decision that matters belongs in `AdvocatraCore`, where it is tested on Linux. Core reads no clock
and makes no ids: both are passed in.

## The vault

```
Application Support/Vault/
  manifest.json     format version, vault id, the master key in wrapped form
  snapshot.json     every record, encrypted
  documents/        one encrypted PDF per file, named by the SHA-256 of its encrypted bytes
  last-backup.txt   the day of the last backup
  backup-plan.json  the backup folder and the days whose files are in it; never in a backup
```

- A random 256-bit master key. Keys for records and for documents are derived from it with HKDF-SHA256.
- AES-256-GCM everywhere, with a fresh nonce each time. The vault id, the purpose and the schema version
  are authenticated with every ciphertext.
- The master key is wrapped twice: with a key from the passphrase (PBKDF2-SHA256, 600,000 rounds) and
  with one from the recovery code. Either opens the vault. Losing both loses it for good.
- Day to day the master key comes from the Keychain, on this device only, behind Face ID or the
  passcode. With `biometryOnly` the passcode is left out, and adding a face or finger to the phone makes
  that key unusable, so that only the passphrase opens the vault.
- Every algorithm is Apple's own: CryptoKit for AES-GCM and HKDF, CommonCrypto for PBKDF2, the Keychain and
  Data Protection. Ours is only the layout of the files, which lets a passphrase open a backup on a new
  phone. iOS has no ready-made format for that.
- Deadline reminders are local notifications, which iOS keeps outside the vault. `DeadlineReminders` puts
  only numbers in them. They are replaced after every change and each time the vault opens.
- Files are left out of iCloud backup, and iOS data protection keeps them closed while the phone is locked.
- A backup is the same files in one container (`BackupArchive`), still encrypted. It is opened and checked
  before it is handed over, and it never replaces a vault that exists.
- Backups by themselves (`VaultBackup.run`) go to a folder the owner picked: one file for each day with
  changes. `BackupKeeping` keeps the newest 14, and the last one of each month for 7 years. Only files that
  this phone wrote are ever removed.

The format was once shared with a web version. `CrossPlatformFixtureTests` keeps its vectors, because
they prove that vaults written by older builds still open.

## The assistant

`AdvocatraCore/Assistant` holds the services (the same code as in Saldima), `MatterBrief`, which writes what is
sent, and `Redaction`, which takes out names, addresses, numbers and the docket as far as the vault knows them.
The key is in the Keychain (`AssistantKey`), on this device only and in no backup. An answer is shown and not
kept. A suggested task is added only by a tap.

## Rules for the format

- A new field is optional, or has a default when it is missing. Old vaults must open for ever.
- Money is `Int` cents. Dates without a time are `YYYY-MM-DD` strings.
- Tax identification numbers, names and file titles are never in the manifest, a log, an error message
  or a file name.
