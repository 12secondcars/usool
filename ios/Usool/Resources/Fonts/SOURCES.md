# Bundled fonts

Downloaded on 1 Dec 2026 with Josh's approval (HUMAN-PENDING H-16) from https://github.com/google/fonts at commit `3be84ecb1cb6f259e6766badc72d86fcb28f5232`. Both families are under the SIL Open Font License 1.1 (licence files alongside). The licence text also ships in Settings → About → Licences (03 Design System §3.1).

| File here | Upstream path | SHA-256 |
|---|---|---|
| `PlusJakartaSans-VariableFont_wght.ttf` | `ofl/plusjakartasans/PlusJakartaSans[wght].ttf` | `89b3fb38aa0d275d7a731d0d817a4f1622b316b4d7fbdedcf02ee9099ff68bc8` |
| `PlusJakartaSans-Italic-VariableFont_wght.ttf` | `ofl/plusjakartasans/PlusJakartaSans-Italic[wght].ttf` | `9529eb888668b6a3c6dd75b6341a2fc5263fb6c9e788822e6117c29dd9e8b115` |
| `Amiri-Regular.ttf` | `ofl/amiri/Amiri-Regular.ttf` | `ab391c4147d054c48976e98322ad0eefe1427aa0e0502a12a4c75d80a70cfcd7` |
| `Amiri-Bold.ttf` | `ofl/amiri/Amiri-Bold.ttf` | `cfccb794268e7d573d857e6d6a67f89cf8a053e8ffd85dfa0c8ec1bb36fc4827` |
| `OFL-PlusJakartaSans.txt` | `ofl/plusjakartasans/OFL.txt` | `995c7199cab65954f545996326755daee7b63cc6b42b06c13da1f9502ab08a99` |
| `OFL-Amiri.txt` | `ofl/amiri/OFL.txt` | `72de68e5954f4fdd24702292ef5a32f003ca960ec9330dc86e5eefb5dffb9b22` |

Plus Jakarta Sans is a variable font covering weights 200 to 800 (the app uses 400 to 800). Amiri ships as Regular (400) and Bold (700), the two weights 03 §3.1 uses. G0-18 registers them and decides whether they live in the app target or the `UsoolDesign` package; it must keep these files byte-identical (a test checks the hashes above).
