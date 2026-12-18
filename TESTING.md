# Hardware acceptance checklist

Record device, OS, package hashes, project, pattern, timing and observations for each run. Back up first. Use a disposable project and keep a known working OS available. Start without modulation, conditional trigs, arp or probability changes.

1. On each native instrument check boot, playback, track defaults, held-step overrides, forced OFF, clearing, lock indicators and save/reload. Verify MIDI tracks remain unchanged. On Digitakt check the pill, three dots and inverted highlights for stripes.
2. Try sustained C3 and C4 on steps 1 and 9 with cutoff locked to 20 and 100. In PARAM expect roughly 40, 60 and 80 at steps 3, 5 and 7. Compare PITCH and BOTH. Remove each endpoint lock in turn and check sound fallback.
3. Test fresh PLAY, wrap, swing, microtiming, track scale and STOP. Check skipped trigs and live edits. On native FM test all four tracks, pool sounds, chords, voice stealing and release tails. Check persistence with nearly full lock storage.
4. Test Taktone with each module alone before combining them. For taktone-scenes check T1–T4 LEDs, edit, remove, toggle, multi-track learning, copy, paste, clear and pattern changes. Confirm that release restores the current sequencer value.
5. With both modules, learn cutoff 120 on T1. Enable its slide and step 9 PARAM slide. Press T1 on step 3 and release on step 7. Expect about 40 at press, 93 at release and 100 at step 9. Repeat with each switch off, then both off. Check that editing T1 leaves the track default intact.
6. Test project reload and shutdown autosave separately. Check for dropouts, stuck notes and sluggish controls under load. Record failures separately for each build.
