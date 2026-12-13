# Notices

This package's Dart code (`lib/`) is MIT-licensed (`LICENSE`). It redistributes
third-party calligraphy, page text and a ported justification engine, all under
their own terms. The full texts ship inside the package as
`assets/LICENSE.madina_font.txt`; include them in your app's licences screen.

## Fonts (`assets/madina.otf`, `assets/oldmadina.otf`)

DigitalKhatt **New Madina** (Modern 1421H Madinah print) and **Old Madina**
(Classic 1405H Madinah print), Version 0.1.

- Copyright © 2020–2024 **Amine Anane**
- Copyright © 2024 **Tarteel Inc.**
- Project: [github.com/DigitalKhatt](https://github.com/DigitalKhatt)
- Licence: **SIL Open Font License 1.1**
  ([official text](https://openfontlicense.org/open-font-license-official-text/),
  [FAQ](https://openfontlicense.org/ofl-faq/))

Both fonts are redistributed **unmodified** inside this package's asset bundle,
loaded at runtime (never at cold start) under the family names
`DigitalKhattMadina` and `DigitalKhattOldMadina`. The Reserved Font Names
("DigitalKhatt New Madina", "DigitalKhatt Old Madina") are respected: a modified
version must not use them, and any redistribution must keep this notice and the
OFL text with the fonts.

## Page text (`assets/madina_pages_v1.json`)

The 604-page, 15-line, 8-line-opening Madani Mushaf page text, derived from
`apps/site-angular/src/app/services/quran_text_madina.ts` in
[DigitalKhatt/digitalkhatt-js](https://github.com/DigitalKhatt/digitalkhatt-js).

- Copyright © DigitalKhatt contributors
- Licence: **MIT** (`github.com/DigitalKhatt/digitalkhatt-js/blob/main/LICENSE`)

It is stored here as plain, uncompressed JSON (the upstream gzip removed) so the
package can build for every Flutter platform without `dart:io`. Reproduce it with
`python3 tool/build_madina_pages_asset.py`.

## Justification engine, page geometry, and Tajweed rules (`lib/src/justify/`, `lib/src/khatt_layout.dart`, `lib/src/tajweed.dart`)

A pure-Dart port of DigitalKhatt's kashida justification engine
(`apps/site-angular/src/app/services/just.service.ts`), the printed-page
geometry and Sajdah overlines defined in `qurantext.service.ts`, and the
rule-based Tajweed classifier (`apps/site-angular/src/app/services/tajweed.service.ts`).

- Licence: **MIT**, as above
- Names are kept close to the TypeScript originals so the port stays auditable;
  where the TS leans on JS regex `d`-flag match indices, this port scans the
  sub-word "base text" explicitly instead.

## Not bundled

No Quran recitation models, no audio, no third-party Dart or Flutter packages.
The package's only runtime dependency is the Flutter SDK itself.
