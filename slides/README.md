# Slide Trigs

Slide Trigs adds pitch and parameter slides to the Digitakt sequencer. Turn on a slide at the step you want to land on. The slide starts at the previous playing trig and runs up to that step. Choose whether you want the slide to affect pitch, parameters or both.

| Setup                             | What you need                                                          |
| --------------------------------- | ---------------------------------------------------------------------- |
| Digitakt MK1 on OS 1.53 or 1.54           | Slide Trigs and Elekloader Core 4.1 or later                           |
| Original Digitone running Taktone | Slide Trigs and Digitakt Core for your chosen base OS, plus the Taktone converter. |


## Install

Choose the Digitakt MK1 .elemod with your OS in the filename. Load the matching stock OS, Core and the .elemod in Elekloader. [Downloads](https://github.com/water-feature/elektron-mods/releases/tag/slide-trigs-v1.0.0)

Back up your projects and try it with a disposable project first.

For Taktone, select the Taktone target in a converter-aware Elekloader build. Run the result through the Taktone converter with your Digitone 1.43 donor and install the converted update. PRs for extended Taktone functionality are in progress upstream.

Both versions passed local build and link checks for Digitakt and Taktone. Hardware testing for 1.0.0 is pending. [Release notes and checksums](../RELEASE.md) · [Build from source](../BUILD.md) · [Hardware checklist](../TESTING.md)

Slide Trigs is GPL-2.0-or-later. Its UI adapts Robbie’s GLIDE, and Model-TG informed how slides into destination steps and across the loop boundary work. [Licence](mod/LICENSE) · [Model-TG](https://github.com/TinyGregAudio/Model-TG)
