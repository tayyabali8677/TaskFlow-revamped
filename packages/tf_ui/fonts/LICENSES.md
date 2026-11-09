# Bundled fonts

All bundled fonts are licensed under the SIL Open Font License 1.1.

| File | Font | Source |
|---|---|---|
| `Inter.ttf` | Inter, variable (opsz, wght) | `google/fonts` `ofl/inter/Inter[opsz,wght].ttf`; licence text in `Inter-OFL.txt` |
| `Tinos-Regular.ttf`, `Tinos-Bold.ttf` | Tinos, by Steve Matteson | `google/fonts` `ofl/tinos/`; its `METADATA.pb` declares `license: "OFL"`, copyright The Tinos Project Authors |
| `NotoNaskhArabic-Regular.ttf`, `NotoNaskhArabic-Bold.ttf` | Noto Naskh Arabic (static, hinted): Arabic and Urdu text and PDF export | `notofonts` repository, `fonts/NotoNaskhArabic/hinted/ttf/`; copyright 2022 The Noto Project Authors (https://github.com/notofonts/arabic); licence text in `NotoNaskhArabic-OFL.txt` (same text as `google/fonts` `ofl/notonaskharabic/OFL.txt`) |

No CJK font is bundled (decision D-14, size): Chinese text uses the system fonts named in `lib/src/theme/scripts.dart`.
