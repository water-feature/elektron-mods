# v1.0.0 · Slide Trigs and Scenes

Three independently installable Elekloader modules share this version. Use [the target guide](README.md) to choose the right engine. No hardware results are available for 1.0.0.

| Module and target | Change | Local verification |
|---|---|---|
| Slide Trigs · Digitakt MK1 1.54 | Destination pitch and parameter slides, track defaults, per-step overrides and range-based machine support | Core 4.5, native link, Taktone solo and paired |
| Slide Trigs · native Digitone MK1 1.43 | Experimental FM slides on TRIG page 2 with selected parameter support | Core 5.5 and seq-events 0.1, native link |
| Scenes · Taktone Core 1.54 | Four held scenes with optional Slide Trigs integration | Core 4.5 with converter, solo and paired in both module orders |

All three packages passed lint and reproduced byte for byte on a second build. Six CLI firmware builds matched the TypeScript engine byte for byte. All three Taktone combinations passed update and recovery verification. Both Scenes configurations passed the 1,989-instruction audit. The combined image passed 42 site checks. Eight host tests and a separate 180-control descriptor check passed.

Earlier user reports covered Slide Trigs 0.6 on Taktone, including a combination with Scenes 0.2. They provide no case-by-case results for this release or evidence for either native target. No emulator or device run was performed. See [hardware checks](TESTING.md) for remaining work.

## SHA-256

```
46f81a4d259631ebc282cdc25fb13b31984467b81c40bc1d7c9b72ef5b4a6d19  scenes-1.0.0-taktone-core-os1.54.elemod
430279e1b7698aa649a1ea9ea35e54405fa03097be94e2111db9b9e12c354d56  slide-trigs-1.0.0-digitakt-mk1-os1.54.elemod
dd384e28db78f20e2cf1a35d36661b5d7f42b1edb170de0b9c6c60b534c9061a  slide-trigs-1.0.0-digitone-mk1-os1.43.elemod
```
