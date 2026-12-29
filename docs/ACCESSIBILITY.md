<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Accessibility and design

What the app does, how it is checked, and what only a person can check. Measured against Apple's Human Interface Guidelines
and the criteria of the Accessibility Nutrition Labels in App Store Connect.

## Rules

| Subject | Rule | Where |
| --- | --- | --- |
| Color | Labels, grounds and separators are the system's. Ours, the quiet gray included, are in `Palette`: 4.5:1 for small text in light and dark, 7:1 with Increase Contrast. | `PaletteTests` |
| Accent | The light of actinium: deep blue on white, pale blue in the dark. Only for what can be tapped. | `AccentColor` |
| Text | System styles, which grow with the setting. Nothing under 11 points. | |
| Large text | Columns become one list, and the overview of the roadmap becomes a list. | `ListColumns`, `RoadmapOverview` |
| Liquid Glass | Only what the system draws: bars, sheets, menus. Pages have none of their own. Strips under a bar use `safeAreaBar`. | |
| Not by color alone | A symbol or words beside every color. Stops behind are filled, stops ahead are hollow. | `RoadmapMap` |
| Errors | A symbol, and VoiceOver says them at once. | `ProblemText` |
| Links in rows | Also an action of the row, for VoiceOver and Voice Control. | `opensSource` |
| Motion | The system's. Our own two animations are a fade and a column, and the column does not move with Reduce Motion. | |

## Checked by a machine

`scripts/audit-accessibility.sh` runs Apple's audit on every screen of the demo practice, in light and dark, with Increase Contrast. It takes half an
hour, so it is started by hand after a change to the screens: `gh workflow run app-store -f action=audit`. What it ignores is written in
`AccessibilityAudit.swift` with the reason. `iphone-access` in the screenshots shows the largest text with Increase Contrast.

## Only a person can check

On a real iPhone and iPad, with a study client, for each of these tasks: add a client, open a matter and move it on the roadmap, scan a
document, fill in a form, make an invoice, make and restore a backup.

- [ ] **VoiceOver:** every task without looking.
- [ ] **Voice Control:** every task without touching. "Show names" and "Show actions" reach everything.
- [ ] **Larger Text:** the largest size, upright and on its side.
- [ ] **Sufficient Contrast, Dark Interface, Differentiate Without Color, Reduced Motion:** with each setting on.

A label in App Store Connect says that all of the common tasks work that way, so none is claimed before this is done.

## Known limits

- **Signing on the screen** needs a finger. A paper can be printed, signed and scanned instead.
- **IRS forms** are the official files. How well a screen reader reads the finished page depends on them. The entries beside the
  page are ordinary fields with names.
- **Values and notes that the system draws** in its lists keep its gray, which is under 4.5:1 until Increase Contrast is on. Our own words use `Palette.quiet`.
