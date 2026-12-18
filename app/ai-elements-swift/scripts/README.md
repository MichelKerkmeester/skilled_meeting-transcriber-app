---
title: "Scripts: Icon Generation and Source Audit"
description: "Standalone Python script that generates the SwiftUI icon source from the pinned Phosphor subset for the AIElementsSwift target."
trigger_phrases:
  - "icon generation scripts"
  - "phosphor icon generation"
  - "swiftui icon source"
version: 1.0.0.0
---

# Scripts: Icon Generation

---

## 1. OVERVIEW

`scripts/` holds the Python script that maintains the icon source of the `AIElementsSwift` target. `generate_icons.py` reads the checked-in Phosphor artwork in `../upstream/phosphor/` and writes the generated Swift source into `../sources/ai-elements-swift/`, the target path the package manifest declares. The script runs by hand. The package does not build or invoke it.

`../upstream/phosphor/` holds the pinned subset of `@phosphor-icons/core` 2.1.1: `bold/`, `fill/` and `regular/` SVG files plus `manifest.json`, which records the package, version, licence and SHA-256 of every file. The subset is MIT licensed; the bundled notice is `../licenses/Phosphor-Icons-MIT.txt`.

---

## 2. KEY FILES

| File | Responsibility |
|---|---|
| `generate_icons.py` | Converts the checked-in Phosphor SVGs into Swift `Path` calls and writes the generated icon source under `../sources/ai-elements-swift/` |

`generate_icons.py` takes no arguments. It reads `upstream/phosphor/{bold,fill,regular}`, checks that the three weights hold the same names, expands SVG arcs and smooth cubic and quadratic segments, and raises `ValueError` on an unsupported SVG element, view box or path command. It rewrites the output only when the generated text differs from the file on disk. The generated source declares `AIIconName`, `AIIconWeight`, `AIIconBadge`, `AIIcon` and `AIIconShape`.

The generated file is `sources/ai-elements-swift/ai-icon.swift`. `ai-icon-image.swift` is hand-written and defines the cached template `NSImage` helper `AIIconImage`.

---

## 3. RELATED

- [`ai-elements-swift`](../README.md) describes the package, its components and the icon API.
- [`ARCHITECTURE.md`](../../ARCHITECTURE.md) holds the architecture document of the app.
- The [fork README](../../fork/README.md) holds the build command and the test gate command in its section 3.
