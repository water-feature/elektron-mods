# Release notes for Slide Trigs and Scenes 1.0.0

This record covers the original release assets. Their taktone-scenes startup hook
conflicts with MNM Voices. Use [taktone-scenes 1.0.1](taktone-scenes-1.0.1.md) for CPU 2 coexistence.

Choose the package with the Digitakt base OS in its filename. Both mods have builds for 1.53 and 1.54.

| Mod | Where it runs | What you need |
| --- | --- | --- |
| [Slide Trigs](slides/README.md) | Digitakt MK1 and Taktone | Matching Digitakt OS and Elekloader Core 4.1 or later. Use the Taktone converter when building for Taktone. |
| [taktone-scenes](scenes/README.md) | Taktone | Matching Digitakt OS, Elekloader Core 4.5 or later, and converter-aware Elekloader with support for Taktone-only packages. |

The packages were checked with Core 4.5. Both base OS versions passed local linking and Taktone conversion checks with each mod on its own and with both installed. The 1.0.0 builds still need hardware testing. Native Digitone uses the TRIG controls for portamento.

## SHA-256

```
6860ddfaaab7ace670a26b12531cb5d9d5c9c03537c210253e7ec131e905e950  scenes-1.0.0-taktone-core-os1.53.elemod
20efe2ad46a3a16da31641a77eeefcaadeaad88dab49343b74614c0c3b35a407  scenes-1.0.0-taktone-core-os1.54.elemod
ca128a84c1d3c49ebf8e2d037dabbba135aa8383826c14e7469fcbd88debbf7e  slide-trigs-1.0.0-digitakt-mk1-os1.53.elemod
0172af498775918d2909afa47a036202ccb73cf90eb5df36195becdbd0ab8436  slide-trigs-1.0.0-digitakt-mk1-os1.54.elemod
```
