# ADR 019: Lesson finder with the on-device Foundation Models (Phase 2)

## Status
Proposed. Nothing is built and no dependency is added. Needs Josh's decision and `code-reviewer`'s privacy review before any code.

## Date
2 Dec 2026

## Context
- ADR 016 and CLAUDE.md rule 1: no AI chat, and no model generates, summarises or rephrases religious content shown to users. ARCHITECTURE §6.3 allows a Phase 2 lesson finder that sends a typed question to a reviewed lesson by id, never shows the model's words, and falls back to keyword search, with its own ADR and privacy review.
- A typed question can be very personal: doubts, family, a conversion not yet shared. It must never leave the phone or be kept.
- Checked in the FoundationModels interface of the iOS SDK in Xcode 27.2 (ADR 017): `SystemLanguageModel.default.availability` is `.available` or `.unavailable` with `.deviceNotEligible`, `.appleIntelligenceNotEnabled` or `.modelNotReady`; `LanguageModelSession(model:tools:instructions:)`; guided generation with `@Generable` and `@Guide`, including `GenerationGuide<String>.anyOf(_:)`; schemas built at run time with `DynamicGenerationSchema(name:description:anyOf:)` taking `[String]` and `GenerationSchema(root:dependencies:)`; `contextSize` and `supportedLanguages`. The same SDK also has `PrivateCloudComputeLanguageModel` (iOS 27 and later), which runs off the device.

## Decision (proposed)
1. **Input.** A "Find a lesson" field on Path. The question is never stored, logged, sent, or put in analytics or crash reports (free text is already never collected, `docs/privacy.md`), and it is cleared when the screen closes.
2. **On-device model only.** `SystemLanguageModel.default`, with `tools: []` so the model can call nothing. Never `PrivateCloudComputeLanguageModel` or any server model; a test and a lint rule keep that type out of the code.
3. **The model returns ids, nothing else.** The output schema is built at run time from the loaded content pack: `DynamicGenerationSchema(name:anyOf:)` over the pack's lesson ids plus `none`. The app checks each returned id against the pack again and shows that lesson's reviewed title and card. Up to three suggestions. No generated text is ever shown.
4. **The prompt.** Fixed instructions in code, plus the pack's lesson titles and path titles so the model can choose. That is input to the model, not output shown to anyone. The whole prompt must fit `contextSize`, checked by a test against the real pack.
5. **Fallback.** Keyword search over lesson titles, path titles and Words when the model is unavailable or not ready, the device language isn't in `supportedLanguages`, the call fails, or the answer is `none`. Keyword search is pure Swift in `UsoolDomain` and is what every other device gets.
6. **Where the code lives.** A `LessonFinder` protocol and the keyword search in `UsoolDomain` (Foundation only); the Foundation Models version in `UsoolPlatform`, the one module that imports device frameworks.
7. **Quality gate.** An evaluation set of plain-language questions with the lessons they should reach, reviewed by `code-reviewer` and approved by Josh, run before release and whenever the pack changes. A wrong lesson is the main risk.
8. **Copy.** Results read as suggestions to read ("These lessons may help"), never as an answer.
9. **No new dependency.** Foundation Models is a system framework on iOS 26; it needs Apple Intelligence hardware.

## Consequences
- People can find the right reviewed lesson in their own words, and nothing generated is ever shown.
- The question stays on the phone.
- Only Apple Intelligence devices get the model; everyone else gets keyword search, so the feature must be good enough without the model.
- Routing mistakes are possible; up to three suggestions, the keyword fallback and the evaluation set limit them.

## Alternatives considered
- **Keyword search only**: The simplest, and shipped as the fallback anyway. It may be enough on its own.
- **On-device sentence embeddings (NaturalLanguage)**: No generative model at all, deterministic, and on more devices. A strong first step to evaluate before adding Foundation Models.
- **A server-side model or Private Cloud Compute**: The question would leave the device. Rejected.
- **A chat that answers**: Rejected by ADR 016.

## Open question (Josh)
Start with keyword search plus on-device embeddings, and add Foundation Models only if the evaluation set shows a real gain?
