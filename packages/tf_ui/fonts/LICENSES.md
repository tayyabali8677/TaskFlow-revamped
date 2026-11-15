# Bundled fonts

All bundled fonts are licensed under the SIL Open Font License 1.1.

| File | Font | Source |
|---|---|---|
| `Inter.ttf` | Inter, variable (opsz, wght) | `google/fonts` `ofl/inter/Inter[opsz,wght].ttf`; licence text in `Inter-OFL.txt` |
| `Tinos-Regular.ttf`, `Tinos-Bold.ttf` | Tinos, by Steve Matteson | `google/fonts` `ofl/tinos/`; its `METADATA.pb` declares `license: "OFL"`, copyright The Tinos Project Authors |
| `NotoNaskhArabic-Regular.ttf`, `NotoNaskhArabic-Bold.ttf` | Noto Naskh Arabic (static, hinted): Arabic and Urdu text and PDF export | `notofonts` repository, `fonts/NotoNaskhArabic/hinted/ttf/`; copyright 2022 The Noto Project Authors (https://github.com/notofonts/arabic); licence text in `NotoNaskhArabic-OFL.txt` (same text as `google/fonts` `ofl/notonaskharabic/OFL.txt`) |
| `Newsreader.ttf` | Newsreader, by Production Type: headings of Grove, Alpine Ledger and Velvet Graphite. Variable (wght 400 to 600, opsz 6 to 72), Latin subset | `google/fonts` `ofl/newsreader/Newsreader[opsz,wght].ttf`; copyright 2020 The Newsreader Project Authors; licence text in `Newsreader-OFL.txt` |
| `Figtree.ttf` | Figtree, by Erik Kennedy: body and numerals of Grove, Alpine Ledger and Velvet Graphite. Variable (wght 400 to 600), Latin subset, `tnum` kept | `google/fonts` `ofl/figtree/Figtree[wght].ttf`; copyright 2022 The Figtree Project Authors; licence text in `Figtree-OFL.txt` |
| `Fraunces.ttf` | Fraunces, by Undercase Type: headings of Ember Moss and Kiln. Variable (wght 400 to 600, opsz 9 to 144) with SOFT 60 and WONK 0 fixed, Latin subset | `google/fonts` `ofl/fraunces/Fraunces[SOFT,WONK,opsz,wght].ttf`; copyright 2018 The Fraunces Project Authors; licence text in `Fraunces-OFL.txt` |
| `InstrumentSans.ttf` | Instrument Sans, by Instrument: body of Kiln. Variable (wght 400 to 600, wdth fixed at 100), Latin subset, `tnum` kept | `google/fonts` `ofl/instrumentsans/InstrumentSans[wdth,wght].ttf`; copyright 2022 The Instrument Sans Project Authors; licence text in `InstrumentSans-OFL.txt` |
| `Sora.ttf` | Sora, by Jonathan Barnbrook and Julian Moncada: text of Etch. Variable (wght 400 to 600), Latin subset, `tnum` kept | `google/fonts` `ofl/sora/Sora[wght].ttf`; copyright 2019 The Sora Project Authors; licence text in `Sora-OFL.txt` |
| `BigShouldersDisplay.ttf` | Big Shoulders Display, by Patric King: the numerals role of Etch. One static instance at weight 800 (cut from the variable file), Latin subset | `google/fonts` `ofl/bigshouldersdisplay/BigShouldersDisplay[wght].ttf`; copyright 2019 The Big Shoulders Project Authors; licence text in `BigShouldersDisplay-OFL.txt` |
| `TfSymbols.ttf` | TfSymbols: a 6 KB subset of Inter holding only U+20A8 (Pakistani rupee), U+20B9, U+20A6, U+20A9, U+2192 and U+2713. First in every theme's font fallback, because the theme fonts lack these signs | cut from `Inter.ttf` above (SIL OFL 1.1, `Inter-OFL.txt`) |

Subsets were made with fontTools (`instancer` to limit the axes, `subset` for Basic Latin, Latin-1 and Extended-A, punctuation, currency signs U+20A0 to U+20C0, arrows, minus and the check mark; all layout features kept, hinting and the DSIG table dropped). The font software is unmodified in design; the OFL allows subsetting and the reserved font names are not used for a modified font beyond these subsets. The Latin-subset sizes are listed in `docs/design/TOKENS.md` section 7 and the P11 report.

No CJK font is bundled (decision D-14, size): Chinese text uses the system fonts named in `lib/src/theme/scripts.dart`.
