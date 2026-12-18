# Scenes 1.0.1 release candidate

Local candidate for Taktone on the original Digitone with Digitakt base OS 1.53 or 1.54. Physical hardware testing is pending. No release has been published for this version.

Scenes now initializes on its first UI tick and leaves the startup hook available to a CPU 2 runtime. Its state and shutdown buffers stay below `0x43580000`. A storage or memory guard error no longer triggers reinitialization. The original Scenes code uses the [MIT license](LICENSE-MIT).

Use Core 4.5 and a converter-aware loader. Combining Scenes with a CPU 2 mod that requests the same heap patch also requires support for shared literal data sites. See [build instructions](BUILD.md) and [hardware checks](TESTING.md).

## Local SHA-256 checksums

```text
073e73d61cf2a1ec6eb73a5ebd31a3628836f81dd3f3cee4f088494856990fd6  scenes-1.0.1-taktone-core-os1.53.elemod
df8e8a86fd222de281f842930c3bacc554336c18cb3f264c2af28390367c4ab8  scenes-1.0.1-taktone-core-os1.54.elemod
```
