# openapi-swift

Tool-only Swift package (ADR 020). It pins the Swift OpenAPI Generator at `exact: "1.14.4"`;
`Package.resolved` pins its own dependencies. Nothing in the app links it.

`make openapi` does four things:
1. exports `api/openapi.json` from the FastAPI app;
2. `normalize_contract.py` writes a copy to `.build/contract.json` in which an optional query
   parameter typed `date | None`, and an optional component property typed `X | None`, lose their
   `null` member (the generator drops such parameters and properties);
3. generates `Types*.swift` (public) from `types-config.yaml`;
4. generates `Client.swift` (internal, so only `UsoolAPIClient` can reach it) from `client-config.yaml`.

Output goes to `ios/Packages/UsoolAPI/Sources/UsoolAPI/Generated/` and is committed.

Check that generation is reproducible (a clean tree stays clean):

    make openapi && git diff --exit-code -- api/openapi.json ios/Packages/UsoolAPI/Sources/UsoolAPI/Generated

The generator's own dependencies (OpenAPIKit, Yams, swift-argument-parser, swift-algorithms and
swift-numerics) are resolved from `Package.resolved` and are used by this tool only.
