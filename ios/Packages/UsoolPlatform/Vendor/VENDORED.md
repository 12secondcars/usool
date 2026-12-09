# Vendored third-party code (ADR 020)

These files are copied unchanged from the upstream repository. Do not edit them.
SwiftLint skips this folder (the root `.swiftlint.yml` excludes `ios/Packages/*/Vendor`). To update, add a
new ADR line, copy fresh files at the new tag and change this table.

| Folder | Upstream | Tag | Commit | Licence | Copied |
|---|---|---|---|---|---|
| `Adhan/` | https://github.com/batoulapps/adhan-swift | 1.5.0 | `a6fa2deee80c5abb0b9ad04466f8ab12b53144e7` | MIT, Copyright (c) 2016 Batoul Apps | 2 Dec 2026 |

- `Adhan/` is upstream `Sources/` (upstream's `Adhan` target has `path: "Sources"`): 17 of its 19 Swift
  files, byte for byte, in the same folders. `Adhan/LICENSE` is upstream's `LICENSE`, unchanged.
- Left out: `Qibla.swift` and `SunnahTimes.swift`. The app does not use them: the qiblah is worked out in
  `UsoolDomain` (ADR 005), and no screen shows the Sunnah times (the middle and last third of the night).
  No other upstream file refers to either.
- Moved from `Sources/Adhan/` to `Vendor/Adhan/` on 3 Dec 2026 (ADR 020 item 2 and addendum A5); the files
  did not change.
- It is the local target `Adhan` (`path: "Vendor/Adhan"` in `Package.swift`), not a product, so no other
  package can import it. `UsoolPlatform`'s `AdhanPrayerCalculator` imports it with `internal import`, and
  it is the only Usool code that does (the on-device prayer-time fallback, ADR 004).
- Check: resolve the tag in a scratch package and run
  `diff -r <checkout>/Sources ios/Packages/UsoolPlatform/Vendor/Adhan`. The only differences are the two
  files left out and `LICENSE`, which is upstream's top-level `LICENSE` (`cmp` it separately).
- Settings needs an Acknowledgements entry for it before release (G3).
