# Adhan Swift (vendored)

The on-device prayer-time fallback (ADR 004), used only by `UsoolPlatform`'s `AdhanPrayerCalculator`.

- Upstream: https://github.com/batoulapps/adhan-swift
- Version: 1.5.0, revision `a6fa2deee80c5abb0b9ad04466f8ab12b53144e7`
- Licence: MIT, Copyright (c) 2016 Batoul Apps (`LICENSE` here, and in each file header)
- Copied: every file under upstream `Sources/` except `Qibla.swift` and `SunnahTimes.swift`, which the app
  does not use (the qiblah is calculated in `UsoolDomain`). No file is edited.

## Why it is copied, not a package dependency

The package graph check (ST-5, `tools/verify/package_graph.py`, frozen after G0) allows no remote Swift
packages. A separate target inside `UsoolPlatform` keeps the library out of `UsoolDomain` (Foundation only) and
out of the public API: it is not a product, and `UsoolPlatform` imports it with `internal import`.

## Checking and updating

- Check: resolve the tag in a scratch package and run `diff -r <checkout>/Sources ios/Packages/UsoolPlatform/Sources/Adhan`.
  The only differences are the two omitted files and the three files added here (`LICENSE`, `README.md`,
  `.swiftlint.yml`).
- Update: copy the new tag's `Sources/` the same way, update the version and revision above, and run the
  `UsoolPlatform` tests (Toronto, high latitude). Upgrading needs an ADR line (ADR 017).
