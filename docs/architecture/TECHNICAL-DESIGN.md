<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Advocatra: technical design

What is built and in what order is in [`../PLAN.md`](../PLAN.md). This file says how.

## Modules

| Module | Holds | Builds on |
| --- | --- | --- |
| `AdvocatraCore` | Records, roadmaps, deadlines, form contents, rules | Linux and Apple |
| `AdvocatraStorage` | Files on disk, backups, Keychain | Apple |
| `AdvocatraForms` | Blank IRS PDFs, drawing forms and letters | Apple |
| `AdvocatraViews` | The roadmap map, drawn by CI for a person to look at | Apple |
| `Advocatra` | SwiftUI screens and Apple adapters | iOS |

A decision that matters belongs in `AdvocatraCore`, where it is tested on Linux. Core reads no clock
and makes no ids: both are passed in.

## The files

```
Application Support/Practice/
  records.json      every record, as JSON
  documents/        one PDF per file, named by the SHA-256 of its bytes
  last-backup.txt   the day of the last backup
  backup-plan.json  the backup folder and the days whose files are in it; never in our own backup
```

- iOS encrypts them. Every file is written with complete protection, so it is closed while the device is locked.
  That needs a passcode, and the app does not open on a device without one. There is no layer of our own.
- `DeviceLock` asks for Face ID, Touch ID or the passcode when the app opens and after 2 minutes away. It is a
  lock on the screen, not on the files, and `appLockOff` turns it off.
- The folder is an ordinary one, so the device's own iCloud or computer backup includes it.
- Deadline reminders are local notifications, which iOS keeps outside the app. `DeadlineReminders` puts
  only numbers in them. They are replaced after every change and each time the app opens.

## Backups

- `PracticeRecords.fileRefs` is every file the records need. Backup, restore and clean-up go by it, so a new kind of
  file has to be added there.
- `BackupArchive` is a plain ZIP file: `records.json` and the PDFs. Any computer opens it.
- A recovery code locks it in the public [age](https://age-encryption.org) format: `age -d backup.zip.age`. `Age` and
  `Scrypt` are Saldima's, and CryptoKit does the sealing. iOS has no ready-made format for a file with a password.
- It is made and opened from file to file, one document at a time, so its size does not count against memory. The most is 4 GB
  and 65,534 documents, because the format is plain ZIP.
- The app makes the code: 120 random bits and a check character. Without its last 5 characters typed from a copy, no locked backup is made.
- `BackupKeys` keeps it in iCloud Keychain, under the name of the code, and never deletes or replaces one. Restoring tries them all first.
- Damaged records never block a restore: they are moved to `records-damaged-N.json` once the backup has been checked.
- In iCloud Drive the file can be the plain ZIP. `BackupFolder.isInICloud` decides at every backup. Anywhere else it is locked or not written.
- A plan with a password from before goes on until the code is saved.
- A backup is opened and checked before it is handed over, and never replaces records that exist.
- `Backup.run` writes to a folder the owner picked: in iCloud Drive `ClientFolders`, with every document once and a file with
  the records for each day, and anywhere else one locked file for each day. `BackupKeeping` keeps the
  newest 14, and the last one of each month for 7 years. Only files that this device wrote are ever removed.

## The assistant

`AdvocatraCore/Assistant` holds the services (the same code as in Saldima), `MatterBrief`, which writes what is
sent, and `Redaction`, which takes out names, addresses, numbers and the docket as far as the records know them.
The key is in the Keychain (`DeviceSecret`), on this device only and in no backup. An answer is shown and not
kept. A suggested task is added only by a tap.

## Rules for the format

- A new field is optional, or has a default when it is missing. Older records must open for ever.
- Money is `Int` cents. Dates without a time are `YYYY-MM-DD` strings.
- Tax identification numbers, names and file titles are never in a log, an error message
  or a file name.
