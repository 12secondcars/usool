# Vendored third-party code (ADR 020)

These files are copied unchanged from the upstream repositories. Do not edit them.
SwiftLint skips this folder (`.swiftlint.yml`). To update, add a new ADR line, copy fresh files
at the new tag and change this table.

| Folder | Upstream | Tag | Commit | Licence | Copied |
|---|---|---|---|---|---|
| `OpenAPIRuntime/` | https://github.com/apple/swift-openapi-runtime | 1.13.4 | `b9ebb3f06f1dac717156a04f0919ad444cbcf8f5` | Apache-2.0 | 2 Dec 2026 |
| `HTTPTypes/` | https://github.com/apple/swift-http-types | 1.8.0 | `bff4b6903cdc99dda49649dd52f46c11cfd3ed50` | Apache-2.0 | 2 Dec 2026 |

- `OpenAPIRuntime/` is upstream `Sources/OpenAPIRuntime/`; `HTTPTypes/` is upstream `Sources/HTTPTypes/`.
  `HTTPTypesFoundation` is not vendored: nothing here imports it.
- Each folder keeps the upstream `LICENSE.txt` and `NOTICE.txt` beside the sources.
- `Package.swift` copies the upstream settings the sources need (`ExistentialAny`,
  `MemberImportVisibility`, `InternalImportsByDefault`, and the `HTTPTypes` availability macros).
  The upstream `FullFoundation` trait is not set: on Apple platforms the sources take the same path
  through `canImport(Darwin)`.
- Both are local targets, not products, so no other Usool package can import them.
- Settings needs an Acknowledgements entry for them before release (G3).
