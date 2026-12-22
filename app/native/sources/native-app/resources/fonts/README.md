---
title: "Inter"
description: "Bundled Inter static font faces, their SIL Open Font License source and SHA-256 checksums."
trigger_phrases:
  - "inter font"
  - "bundled fonts"
  - "font checksums"
  - "sil open font license"
version: 1.0.0.0
---

# Inter

---

## 1. OVERVIEW

Bundled under the SIL Open Font License. See OFL.txt. Copyright 2016 The Inter
Project Authors ([inter](https://github.com/rsms/inter)).

Source: the [Inter 4.1 release](https://github.com/rsms/inter/releases/tag/v4.1), `Inter-4.1.zip`, retrieved 2026-12-11. The six
faces are the upstream static instances in `extras/ttf/`, copied unchanged:
Regular, Medium, SemiBold and Bold upright, Italic and Bold Italic. Their
PostScript names are `Inter-*`, the file names match them, and the family name is
Inter, so AppKit bold/italic conversion and SwiftUI resolve the same faces.

---

## 2. USAGE

Inter is the typeface of the Raycast Style Reference the app follows
(`design-system/styles/raycast/DESIGN.md`). The app uses weights 400, 500 and 600.
Bold exists for markdown bold and the bold italic pair. `AppFonts` turns on
tabular figures, so counters and timers keep their width as digits change.

The application loads this SwiftPM resource directory once per process. Do not
depend on locally installed fonts. There is no runtime font conversion or network
dependency.

---

## 3. CHECKSUMS

SHA-256 of the release archive and of each face:

```text
9883fdd4a49d4fb66bd8177ba6625ef9a64aa45899767dde3d36aa425756b11e  Inter-4.1.zip
40d692fce188e4471e2b3cba937be967878f631ad3ebbbdcd587687c7ebe0c82  Inter-Regular.ttf
97ad806f526e41546d46365bb3a393145f75b7b1568913db74549ad8b8dba872  Inter-Medium.ttf
78a843fade9d4612a5567302fb595b56976eb5fcebf4fea5a5912d638bafcde3  Inter-SemiBold.ttf
288316099b1e0a47a4716d159098005eef7c0066921f34e3200393dbdb01947f  Inter-Bold.ttf
bbc051dd204b5019a1aa0bc0ae2aa8a05ab13e7a3f979fa357631dc7feb6833a  Inter-Italic.ttf
948405a16cdc62701da5f4005ed068ca5f4d27061d98f7974ccfc37831d9581d  Inter-BoldItalic.ttf
```
