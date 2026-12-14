# Slide Trigs and Scenes

Choose the module for the engine running on your instrument. Each module installs independently with its listed dependencies. All three v1.0.0 candidates still need hardware testing.

| Instrument and OS | Module | Required components |
|---|---|---|
| Digitakt MK1 1.54 | [Slide Trigs](slides/mod) | Core ≥4.1 |
| Digitone MK1 1.43, native FM | [Slide Trigs](slides/dn1) | Core ≥5.1 and seq-events for 1.43 |
| Original Digitone running Taktone Core 1.54 | [Scenes](scenes/mod) | Digitakt Core ≥4.5 and the Taktone converter |
| Original Digitone running Taktone Core 1.54 | Slide Trigs, Digitakt build | Digitakt Core and the Taktone converter |

See [release notes and hashes](RELEASE.md), [build instructions](BUILD.md) and [hardware checks](TESTING.md).

## Installation

Back up your projects and keep a known working OS available. In Elekloader load your own matching stock OS, add Core and the dependencies above, then add the chosen .elemod and check the build. Use a disposable project first. Neither Sophie nor Monomachine Voices is required.

For Taktone, use a [converter-aware loader](BUILD.md), Digitakt 1.54 stock and the Taktone target. Select either module or both. Run the resulting intermediate through [Taktone Core](https://github.com/water-feature/taktone) with the Digitone 1.43 donor. **Never send the Digitakt intermediate to a Digitone.** Use only the converted receiver appropriate to the device. Scenes cannot run on a stock Digitakt or native Digitone.

## Slide Trigs

On an audio track use TRIG G for SLIDE and H for PITCH, PARAM or BOTH. On native Digitone use TRIG page 2 on a synth track. Turn an encoder to set the track default. Hold a destination step in grid recording to override it, including forcing SLIDE off.

For a first slide, enter sustained notes at steps 1 and 9. Lock cutoff to 20 and 100 respectively. Enable SLIDE at step 9 and choose PARAM. At normal timing expect cutoff near 60 on step 5. PITCH changes the note interval instead. BOTH ramps pitch and eligible controls together.

The previous playing note starts the ramp. Locks take priority over sound values. Timing accounts for swing, microtiming and wrap. A fresh start has no incoming slide. Conditional skips and generated notes can invalidate the predicted destination.

On Digitakt and Taktone, leave GLIDE out because it shares controls and storage. Added machines must match at both ends. Visible standard knobs with at least 33 whole values qualify regardless of name. Hidden and custom-drawn controls are skipped.

Native FM uses standard knobs and text. Its 38 allowed slots cover selected FM, filter and amp controls. Ratios, algorithms, routing and switches stay unchanged. Voices keep the source chord shape during the glide. Full lock storage can omit saved lanes, copy/paste omits them and clearing a pattern can retain them. Individual held-encoder clear is unavailable.

## Scenes

Hold T1–T4 and turn a parameter to learn it. Release to restore live values. Push the encoder while holding the scene to remove a target. Hold FUNC before pressing a scene to toggle it. Use scene + REC to copy, destination + STOP to paste and scene + PLAY to clear and disable.

With both modules installed, hold a scene and turn TRIG G to change its slide setting independently. Scene ON glides into the press. The next trig’s effective switch controls release. PITCH leaves scene parameters unchanged by the slide engine.

Scenes reserves half the 16 MiB buddy heap. Avoid Monomachine Voices and any other owner of that memory. **Standard Transfer exports omit scene data.** Persistence, shutdown timing and audio load need hardware checks.

## Credits and licensing

Slide Trigs is [GPL-2.0-or-later](slides/mod/LICENSE). The UI adapts Robbie’s GLIDE. [Model-TG](https://github.com/TinyGregAudio/Model-TG) informed destination and wrap behavior. The note construction and synth start hooks in [events.s](slides/mod/events.s) are candidates for shared Core events.

Scenes adapts water-feature/taktone Extended macro runtime, getter, storage, pattern and partial assembly. The [upstream credits](https://github.com/water-feature/taktone#acknowledgements) do not establish a redistribution licence for all original contributions. Confirm permission and applicable terms before distributing Scenes or publishing this combined source tree. The Slide Trigs licence applies to Slide Trigs only.
