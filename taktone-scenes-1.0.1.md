# taktone-scenes 1.0.1

For Taktone on the original Digitone with Digitakt base OS 1.53 or 1.54. Physical hardware testing is pending.

taktone-scenes now initializes on its first UI tick and leaves the startup hook available to a CPU 2 runtime. Its state and shutdown buffers stay below `0x43580000`. A storage or memory guard error no longer triggers reinitialization. The original taktone-scenes code uses the [MIT license](LICENSE-MIT).

Use Core 4.5 and a converter-aware loader. Combining taktone-scenes with a CPU 2 mod that requests the same heap patch also requires support for shared literal data sites. See [build instructions](BUILD.md) and [hardware checks](TESTING.md).

## SHA-256 checksums

```text
754f8971a810b662fceb0fc9247329dae767a5f99e0b739d32e81f82aac6cd67  taktone-scenes-1.0.1-os1.53.elemod
b6f100bb279d0f5a5ed8f4bff0cc3b832ac82b0305d5f455ad14e8d8844a45e1  taktone-scenes-1.0.1-os1.54.elemod
```
