# Scenes

Scenes adds four scenes on T1–T4 in Taktone. Hold a scene and turn a knob to learn a parameter. Release the scene to return to the live value. Compatible with slide trigs: p-lock slide on a scene and it will slide to the locked values when engaged. Hold a scene and turn TRIG G to set the slide.

Scenes uses CPU 1 and initializes once on the first UI tick. Its memory stays within `0x431b8000..0x4357ffff`. Monomachine Voices uses the range starting at `0x43580000`. Both request the same heap patch, so use a loader that accepts identical literal data patches. Standard Transfer exports omit scene data.

[Source](mod) · [Hardware checklist](../TESTING.md)

## Install

For CPU 2 coexistence, build Scenes 1.0.1 from this source. The original release still owns the startup hook. Choose the Scenes .elemod that matches the Digitakt base OS you use to build Taktone, either 1.53 or 1.54. Load it with the matching stock OS and Digitakt Core in Elekloader, select the Taktone target, then pass the result through the Taktone converter with the Digitone 1.43 donor. [Original 1.0.0 downloads](https://github.com/water-feature/elektron-mods/releases/tag/scenes-v1.0.0)
