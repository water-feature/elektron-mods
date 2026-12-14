# Building v1.0.0

Use a clean checkout of [water-feature/elekloader at 67bbcdc](https://github.com/water-feature/elekloader/tree/67bbcdc2660697d36b321170f726c8d4ac1a529f). Both the Python CLI and the web engine come from that checkout. It includes the restriction on converter-only packages. Upstream main at 5aa425f accepts the two Slide Trigs packages and rejects the Scenes converter field.

Requirements include Python 3.13, Node 24 with TypeScript support, a host C compiler, m68k-elf GCC and binutils, shasum and [Taktone Core](https://github.com/water-feature/taktone/tree/main/taktone-core) with its internal tools. The reference build used GCC 16.2.0. Supply local stock images. Set the following variables to absolute paths before running from the repository root.

| Variable | Input |
|---|---|
| SDK | Elekloader checkout root |
| TAKTONE | Taktone Core directory containing patch.py and internal |
| DT | Digitakt MK1 OS 1.54 SysEx |
| DN | Digitone MK1 OS 1.43 SysEx |

```sh
work=$(mktemp -d)
sh build.sh "$work/release"
(cd "$work/release/assets" && shasum -a 256 -c ../SHA256SUMS)
```

Use a fresh output path. Only the three files under assets are release candidates. Keep the parent directory private. It includes local firmware, dependencies, converter outputs, logs and symbol maps. Compare the resulting hashes with [the release record](RELEASE.md).

Run `sh slides/host-test.sh` with SDK set for the eight hardware-independent tests. The optional `python3 slides/test_mnm.py PACKAGE MANIFEST` checks a separately supplied MNM Voices 1.0 package against its own source manifest. It exercises machine descriptors without linking that package into the release.

## Verification

[check.py](check.py) runs lint, native links, Taktone links in both orders and [web engine comparisons](web.mjs). Scenes uses standalone lint followed by a converter-aware link. The converter produces update and recovery receivers for each standalone mod and the combined pair. [Slides checks](slides/verify_conversion.py) inspect patched sites and shutdown code. [Scenes checks](scenes/verify.py) inspect panel layout, event handlers, instruction legality and cross-module references.

[verify.py](verify.py) compares manifests, package metadata, source hashes, stock hashes and linked package hashes. It reads the actual relocated words, including addends. Absent weak imports must resolve to core_zero. With both mods present the versioned symbols slide_overlay_v1 and taktone_scenes_v1 connect press, release and editing. The suite also requires rejection of both wrong-device Slide Trigs builds, Scenes on stock, missing seq-events and a synthetic export collision.
