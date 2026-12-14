# Mod Shop submission drafts

Use [Submit a mod](https://github.com/elekloader/shop/issues/new?template=submit-mod.yml) once per approved listing after publication. No submission has been made. The proposed repository is `water-feature/elektron-mods`. Confirm its final slug before use. Set Release tag to `v1.0.0`, leave commit blank, and select exactly the listed filename in **Only these files**. Leave Updates unticked for the Shop default. Complete the authorship and firmware declarations only after confirming both.

## Slide Trigs · Digitakt MK1

- **Only these files** — `slide-trigs-1.0.0-digitakt-mk1-os1.54.elemod`
- **Summary** — Slide pitch, supported parameters or both into a destination trig on Digitakt MK1 OS 1.54. Set track defaults and override individual steps. Requires Core 4.1 or later. Conflicts with GLIDE.
- **Tested on a unit** — No hardware test of 1.0.0. Host tests and local CLI and web engine builds passed with Core 4.5. Earlier Taktone reports do not cover native Digitakt.
- **Licence** — Leave blank. The package declares GPL-2.0-or-later.

## Slide Trigs · native Digitone MK1

Hold until the Shop supplies seq-events for Digitone MK1 OS 1.43. Recheck the exact target before submission. Keep the dependency separate from this release.

- **Only these files** — `slide-trigs-1.0.0-digitone-mk1-os1.43.elemod`
- **Summary** — Experimental destination slides on native Digitone MK1 OS 1.43 synth tracks. Use TRIG page 2 for pitch and selected FM, filter and amp controls. Requires Core 5.1 or later and matching seq-events.
- **Tested on a unit** — No hardware test. Simulated voice tests and local CLI and web engine builds passed with Core 5.5 and seq-events 0.1. Chords, stealing and saved lanes need hardware checks.
- **Licence** — Leave blank. The package declares GPL-2.0-or-later.

## Scenes · internal copy on hold

Do not submit until the Shop accepts and enforces converter-restricted packages and distribution rights are confirmed. Preserve the converter field. If licensing changes the manifest, rebuild and replace the hashes before release.

- **Only these files** — `scenes-1.0.0-taktone-core-os1.54.elemod`
- **Summary** — Hold T1–T4 to apply four pattern scenes on an original Digitone running Taktone Core 1.54. Requires the Taktone converter and Digitakt Core 4.5 or later. Slide Trigs integration is optional.
- **Tested on a unit** — No hardware test of 1.0.0. A user reported an earlier Scenes 0.2 and Slide Trigs 0.6 combination working on Taktone. Both receiver types passed local static checks for 1.0.0.
- **Licence** — Unresolved. Obtain permission and a compatible redistribution licence for the adapted Taktone assembly.

## Local preflight

At [Shop e9924c9](https://github.com/elekloader/shop/tree/e9924c996cffe56fd97905fbbf674405bd05331d), the catalog lists Digitone seq-events for 1.44. No matching 1.43 entry was identified. The [submission checker](https://github.com/elekloader/elekloader/blob/5aa425f8336f2cdf37660d734afc421abb4f65ff/packaging/submit_mod.py) was exercised offline with the three local assets, local cores and an empty test catalog. It accepted the Digitakt selection, required matching seq-events for Digitone and rejected the Scenes converter field. This simulation cannot check live catalog conflicts or GitHub release hashes.

[Upstream #503](https://github.com/elekloader/elekloader/pull/503) tracks restricted modules. Converter choice in the Shop UI alone does not establish support for restricted manifests. Recheck both submission and installation before listing Scenes.
