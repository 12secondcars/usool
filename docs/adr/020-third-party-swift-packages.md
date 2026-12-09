# ADR 020: Third-party Swift code for G1: Adhan Swift and the Swift OpenAPI Generator

## Status
Accepted (2 Dec 2026) for the libraries, the exact versions and which package may use each. How the code enters the build (vendored local targets, below) is the only way the frozen gate allows; the orchestrator confirms it or asks Josh to amend ST-5 (open question below). The addendum of 3 Dec 2026 records what G1 built; the Adhan layout difference in it (A5) is open.

## Date
2 Dec 2026

## Context
- ADR 004 chose Adhan Swift for the on-device prayer-time fallback (G1-03). ARCHITECTURE §3 says `UsoolAPI` is generated from `api/openapi.json` (G1-26). ADR 012 and ADR 017: every third-party Swift package needs an ADR line first, pinned to an exact version.
- The package-graph check ST-5 (`tools/verify/package_graph.py`, frozen at tag `g0-complete`) reports any `.package(url:)` in `ios/Packages/*/Package.swift` as "has a remote dependency (needs an ADR; not allowed in G0)". It has no allowlist, and `tools/verify/tests/test_package_graph.py::test_remote_package_fails` pins that behaviour. `make verify-g1` reruns `verify-g0`, so one remote package in any Usool package fails both gates. A local target inside a package is not a package dependency, so ST-5 accepts it and still enforces the one-way graph between Usool packages.
- Versions were read from the official repositories on 2 Dec 2026 (`git ls-remote --tags`, the release pages and each tag's `Package.swift` and licence file).

## Decision

| Library | Exact version | Commit | Licence | May be used by | Role |
|---|---|---|---|---|---|
| Adhan Swift, `github.com/batoulapps/adhan-swift` | 1.5.0 | `a6fa2deee80c5abb0b9ad04466f8ab12b53144e7` | MIT (Batoul Apps, 2016) | `UsoolPlatform` only (`Sources/PrayerCalc`, behind the `DeviceCalculator` protocol that `UsoolDomain` declares) | Device prayer times (ADR 004). Imports only Foundation; 19 files, 1,648 lines |
| Swift OpenAPI Generator, `github.com/apple/swift-openapi-generator` | 1.14.4 | `fbf4512ebc69ccbca33aa3c5fa4393887e687b76` | Apache-2.0 | No Usool package. Build tool for `make openapi` only, never linked into the app | Writes `ios/Packages/UsoolAPI/Sources/UsoolAPI/Generated/` ahead of time; the output is committed |
| Swift OpenAPI Runtime, `github.com/apple/swift-openapi-runtime` | 1.13.4 | `b9ebb3f06f1dac717156a04f0919ad444cbcf8f5` | Apache-2.0 | `UsoolAPI` only | The types the generated code calls (the generator's docs: generated code always depends on it) |
| Swift HTTP Types, `github.com/apple/swift-http-types` | 1.8.0 | `bff4b6903cdc99dda49649dd52f46c11cfd3ed50` | Apache-2.0 | `UsoolAPI` only | The runtime's only dependency |
| Swift OpenAPI URLSession, `github.com/apple/swift-openapi-urlsession` | 1.4.0 | `c97e0f0187d95542b4a254f5bb4dc67f43bf73c9` | Apache-2.0 | `UsoolAPI` only | The `ClientTransport` over `URLSession`. Needs `DequeModule` from swift-collections 1.7.7 (`1fafba0208bc3daf47ecd707fc41d2f40c4337e7`, Apache-2.0 with Runtime Library Exception), which needs two more internal targets |

The versions are compatible with each other as their manifests declare them: generator 1.14.4 asks for runtime `from: 1.13.0` and HTTP Types `from: 1.7.0`; URLSession 1.4.0 asks for runtime `from: 1.11.0`. Their manifests need Swift tools 6.0 (Adhan), 6.1 (HTTP Types, URLSession), 6.2 (generator, runtime) and 6.4 (swift-collections 1.7.7); the toolchain is Swift 6.4.2 (ADR 017).

**How the code enters the build, under the frozen ST-5:**
1. No `.package(url:)` in any `ios/Packages/*/Package.swift`.
2. **Adhan Swift** is vendored as a local target named `Adhan` inside the `UsoolPlatform` package: the `Sources/` files copied unchanged from the 1.5.0 commit into `ios/Packages/UsoolPlatform/Vendor/Adhan/`, with its `LICENSE` and a `VENDORED.md` that records the upstream URL, tag, commit and copy date. The `UsoolPlatform` target depends on the target `Adhan`; `Adhan` is not a product, so no other package can import it. (Owner: formulas-engineer, G1-03.)
3. **The generator** is pinned with `exact: "1.14.4"` in a tool-only Swift package outside `ios/Packages` (for example `tools/openapi-swift/`, with its `Package.resolved` committed). ST-5 doesn't read it and nothing in the app links it. `make openapi` runs it in the documented ahead-of-time mode (`generate --mode types --mode client --output-directory …`); G1-26 checks the exact flags against the 1.14.4 docs.
4. **The runtime and HTTP Types** are vendored the same way as Adhan, as local targets inside the `UsoolAPI` package (`ios/Packages/UsoolAPI/Vendor/`), sources unchanged, licence and NOTICE files kept.
5. **The transport.** Vendoring OpenAPIURLSession means vendoring its 3,373 lines (2,898 of them streaming support) plus three swift-collections targets, for an API of seven small JSON routes. G1-26 should instead implement the runtime's `ClientTransport` in `UsoolAPI` over `URLSession.data(for:)` and test it with the URLProtocol stubs it already plans. OpenAPIURLSession 1.4.0 stays the approved version if the open question below is settled the other way.
6. `UsoolDomain` still imports only Foundation; `UsoolUI` still depends only on `UsoolDesign` (ST-5 unchanged).

## Consequences
- ST-5, `make verify-g0` and `make verify-g1` stay green, and the one-way graph between Usool packages is still enforced by the compiler.
- Third-party code is in the repo, so every update is a reviewed diff. An update is a new ADR line plus a fresh, unchanged copy at the new tag; `VENDORED.md` must match.
- Dependabot does not see vendored code. Recheck these upstream releases whenever ADR 017's versions are reviewed.
- SwiftLint lints everything under `ios/`. The vendored folders need a path exclusion in `.swiftlint.yml` (`ios/Packages/*/Vendor`, owner `test-runner`), because they are third-party and must stay byte for byte as upstream. The guardrail checks still apply: at 1.5.0 and 1.13.4 the sources contain no `swiftlint:disable`, and their `print(` calls are only inside doc comments.
- MIT and Apache-2.0 both need the copyright and licence text shipped. Settings needs an Acknowledgements entry before release (G3).
- Privacy: Adhan runs entirely on the device and makes no network calls. The runtime and HTTP Types collect nothing. Neither changes what leaves the phone (rounded area key only, ARCHITECTURE §5.1).

## Alternatives considered
- **`.package(url:, exact:)` in `UsoolPlatform` and `UsoolAPI`**: The normal SwiftPM route, visible to Dependabot. It fails the frozen ST-5, so G0 and G1 can't pass.
- **Hiding the URL from ST-5's pattern** (a variable or computed string): Rejected. It defeats the check instead of meeting it.
- **Declaring the packages only in the Xcode project**: A local package can't import a module it doesn't declare, and it would hide the dependency from the package graph.
- **Writing our own prayer-time maths**: ADR 004 already chose Adhan Swift; astronomical edge cases (high latitudes, the date line fix in 1.5.0) are where home-grown code goes wrong.
- **A hand-written API client**: Contradicts ARCHITECTURE §3 and G1-26 ("Generated code is committed and regenerates identically").
- **The generator as a SwiftPM build plugin in `UsoolAPI`**: Makes the generator a remote dependency of `UsoolAPI` (fails ST-5) and runs it on every build. G1-26 asks for committed output.

## Open question (orchestrator, then Josh)
Vendoring is the only route the frozen ST-5 allows. If Josh would rather use normal remote pins (`exact:` versions, a committed `Package.resolved`, Dependabot coverage), ST-5 needs an allowlist of the URLs in this ADR, which means changing `tools/verify/` after `g0-complete`. Only Josh can authorise that. The versions above apply either way.

## Addendum (3 Dec 2026): what G1 built
Facts recorded after G1-03 and G1-26 merged. The decision above is unchanged; the Adhan layout difference in A5 is open.

**A1. The generator's build-time dependencies.** `tools/openapi-swift/Package.swift` (tools version 6.2, macOS 14) pins the generator with `exact: "1.14.4"`. Its committed `Package.resolved` pins:

| Package | Location | Version | Revision |
|---|---|---|---|
| swift-openapi-generator | `github.com/apple/swift-openapi-generator` | 1.14.4 | `fbf4512ebc69ccbca33aa3c5fa4393887e687b76` |
| OpenAPIKit | `github.com/mattpolzin/OpenAPIKit` | 6.4.0 | `5b72eb9a6b23b1fec439d9a0bf38f115400421f9` |
| Yams | `github.com/jpsim/Yams` | 6.3.0 | `a2bfbce1e81b25c497111762e8082d1062c9cee0` |
| swift-argument-parser | `github.com/apple/swift-argument-parser` | 1.8.2 | `6a52f3251125d74daf04fcbd5e6f08a75d074382` |
| swift-algorithms | `github.com/apple/swift-algorithms` | 1.2.1 | `87e50f483c54e6efd60e885f7f5aa946cee68023` |
| swift-numerics | `github.com/apple/swift-numerics.git` | 1.1.1 | `0c0290ff6b24942dadb83a929ffaaa1481df04a2` |

They run only inside `make openapi`. No Usool package and nothing under `ios/` links them. Their licences are not recorded in this ADR.

**A2. Access levels.** `make openapi` runs the generator twice: `types-config.yaml` (`accessModifier: public`) writes the `Types*.swift` files, and `client-config.yaml` (`accessModifier: internal`) writes `Client.swift`, whose `Client` is `internal struct Client: APIProtocol`. `UsoolAPIClient` (a public actor in `UsoolAPIClient.swift`) is the only public entry for calling the server. Its location routes take an `AreaKey`, which rounds to 2 decimal places in its initialiser, and it returns the public generated `Components.Schemas` types.

**A3. The transport.** Item 5 was followed. `URLSessionTransport` (`ios/Packages/UsoolAPI/Sources/UsoolAPI/URLSessionTransport.swift`) implements the runtime's `ClientTransport` over `URLSession.data(for:)`, is internal to `UsoolAPI`, and caps bodies at 1 MiB. Swift OpenAPI URLSession and swift-collections are neither vendored nor linked.

**A4. The runtime and HTTP Types** are vendored under `ios/Packages/UsoolAPI/Vendor/` as item 4 decided: `OpenAPIRuntime/` (1.13.4, `b9ebb3f06f1dac717156a04f0919ad444cbcf8f5`) and `HTTPTypes/` (1.8.0, `bff4b6903cdc99dda49649dd52f46c11cfd3ed50`), each with upstream `LICENSE.txt` and `NOTICE.txt`, recorded in `Vendor/VENDORED.md`. Both are local targets, not products. `HTTPTypesFoundation` is not vendored. The root `.swiftlint.yml` excludes `ios/Packages/*/Vendor`.

**A5. Adhan Swift layout (open).** Item 2 decided `ios/Packages/UsoolPlatform/Vendor/Adhan/` with a `VENDORED.md`. As merged in G1-03, Adhan Swift 1.5.0 (`a6fa2deee80c5abb0b9ad04466f8ab12b53144e7`) is the `Adhan` target at the default SwiftPM path `ios/Packages/UsoolPlatform/Sources/Adhan/`. The differences:
- The folder is `Sources/Adhan/`, not `Vendor/Adhan/`, so the root `ios/Packages/*/Vendor` SwiftLint exclusion does not cover it. A nested `Sources/Adhan/.swiftlint.yml` turns off 12 rules for that folder instead; the Usool custom rules still apply there.
- The record is `Sources/Adhan/README.md` (upstream URL, version, revision, licence), not `VENDORED.md`, and it has no copy date.
- Upstream's `Qibla.swift` and `SunnahTimes.swift` are left out, so the folder holds 17 of upstream's 19 Swift files.

The target is not a product, and `AdhanPrayerCalculator` imports it with `internal import`, as item 2 intended. A doubt review is assessing this layout. Until it reports, the difference stays open and nothing is moved.
