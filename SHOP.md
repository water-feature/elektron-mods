# Mod Shop submission drafts

Use [Submit a mod](https://github.com/elekloader/shop/issues/new?template=submit-mod.yml) once per approved listing after publication. No submission has been made. Use `water-feature/elektron-mods` as the repository. Use the release tag under the relevant mod below, leave commit blank, and select exactly the listed filenames in **Only these files**. Leave Updates unticked for the Shop default. Complete the authorship and firmware declarations only after confirming both.

## Slide Trigs · Digitakt MK1

Use release tag `slide-trigs-v1.0.0`.

- **Only these files** — `slide-trigs-1.0.0-digitakt-mk1-os1.53.elemod` and `slide-trigs-1.0.0-digitakt-mk1-os1.54.elemod`
- **Summary** — Slide pitch, supported parameters or both into a destination trig on Digitakt MK1 OS 1.53 or 1.54. Set track defaults and override individual steps. Requires Core 4.1 or later. Conflicts with GLIDE.
- **Tested on a unit** — No hardware test of 1.0.0. Host tests and local CLI and web engine builds passed with Core 4.5. Earlier Taktone reports do not cover native Digitakt.
- **Licence** — Leave blank. The package declares GPL-2.0-or-later.

## Scenes · internal copy on hold

The `scenes-v1.0.0` tag identifies the original assets. Keep this draft on
hold until a release contains the rebuilt Scenes packages. Verify the tag,
filenames and hashes against that release before submitting.

Do not submit until the Shop accepts and enforces converter-restricted packages. Preserve the converter field. Check the [candidate hashes](SCENES-1.0.1.md) before release.

- **Only these files** — `scenes-1.0.1-taktone-core-os1.53.elemod` and `scenes-1.0.1-taktone-core-os1.54.elemod`
- **Summary** — Hold T1–T4 to apply four pattern scenes on an original Digitone running Taktone. Requires the Taktone converter and Digitakt Core 4.5 or later. Slide Trigs integration is optional.
- **Tested on a unit** — Physical testing of Scenes 1.0.1 is pending. Both OS variants passed local linking and conversion checks.
- **Licence** — MIT for the current local source. Rebuild and verify the exact release assets before submission.

## Local preflight

[Upstream #503](https://github.com/elekloader/elekloader/pull/503) tracks restricted modules. Converter choice in the Shop UI alone does not establish support for restricted manifests. Recheck both submission and installation before listing Scenes.
