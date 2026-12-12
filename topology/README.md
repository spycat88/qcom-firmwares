# topology/

The m4 sources of every AudioReach topology in this repo (`qcom/<soc>/*-tplg.bin`), and the script that
builds them with Linaro's [audioreach-topology](https://github.com/linux-msm/audioreach-topology) macros.
A new board needs its source here and one line in `build.sh`'s list naming the file the kernel loads,
`qcom/<card driver name>/<card model>-tplg.bin`; `build.sh` fails on a source that is not in the list.

CI (`.github/workflows/topology.yml`) runs `build.sh` whenever `topology/` changes: a push to main commits
the rebuilt binaries and their `sha256sums.txt` rows, and a pull request fails until its binaries match
(the built ones are attached to the run). To build locally:

```
docker run --rm -v "$PWD":/q -w /q debian:trixie sh -c \
  'apt-get update -qq && apt-get install -y -qq alsa-utils m4 git ca-certificates >/dev/null && topology/build.sh'
```

`build.sh` pins audioreach-topology at `b4c1510fe6686ab8053715a02c34bec875ca5c6c` and applies `patches/`:
0001 gives DisplayPort widgets their stream name, which every DisplayPort topology built since
audioreach-topology `7ce8492` lacks. alsatplg's "undefined widget/stream" warnings for MI2S and VA stream
names are expected: the kernel's back-end DAIs provide them.

PCM playback streams use `audioreach/subgraph-stream-vol-pull-playback.m4`, Linaro's playback subgraph with
the DSP's push-pull module (`audioreach/module_shmem_pull.m4`) in place of the write shared-memory endpoint:
the DSP reads the PCM ring itself and reports an exact position. Compress and capture streams keep their
endpoints, because the kernel's compress path has no push-pull support.

| Source | Builds | From |
|---|---|---|
| `AnbernicRG55G1.m4`, `RetroidPocketClassic.m4`, `audioreach/subgraph-device-i2s-playback-mfc.m4` | `sm8450/AnbernicRG55G1`, `sm8450/RetroidPocketClassic` | [ROCKNIX/distribution](https://github.com/ROCKNIX/distribution) `projects/ROCKNIX/devices/SM4450/topology` at `933a6e2b427d397c8b3bc990a13d9dad8765c013` |
| `MangmiAirX.m4` | `sm8450/MangmiAirX`, `sm8450/MangmiAirY` | RetroForge os-build `firmware/topology` |
| `AYN-Odin2.m4` | `sm8550/AYN-Odin2`, `sm8550/AYN-Thor` | [AYNTechnologies/audioreach-topology](https://github.com/AYNTechnologies/audioreach-topology) `ayn/sm8550` at `25a402b78c01788495c0c905c3e0717453f09857` |
| `SM8550-APS.m4` | `sm8550/SM8550-APS` | [sunflower2333/audioreach-topology](https://github.com/sunflower2333/audioreach-topology) at `d645e2a4957cd2697df2e55804fe30e47a0d606b`, plus the MultiMedia4 capture, MultiMedia5 compress and DisplayPort paths of the binary it replaces |
| `SM8650-APS2.m4` | `ayaneo-ps2/SM8650-APS2` | audioreach-topology's own `SM8550-HDK.m4` at `b4c1510fe6686ab8053715a02c34bec875ca5c6c`, which it builds as the Pocket S2 topology linux-firmware ships (`qcom/sm8650/ayaneo/ps2/`) |
| `SM8750-AYN.m4`, `SM8750-KONKR.m4` | `sm8750/SM8750-AYN`, `sm8750/SM8750-AYN-Portal` (AYN Odin 3 Portal), `sm8750/SM8750-KONKR` | [armada-os/armada](https://github.com/armada-os/armada) `audio_topology/sm8750` at `d5c23cd7831a765942559a0351859a7577afc18b` |
| `ELIZA-RetroidPocket-I2S.m4` | `eliza/ELIZA-RetroidPocket-I2S` | [armada-os/armada](https://github.com/armada-os/armada) `audio_topology/eliza` at `1b917943`: [RetroidPocket/audioreach-topology](https://github.com/RetroidPocket/audioreach-topology) `2c2f735ae853e450ea50142435a6585c32711509`'s m4 with armada's S32_LE speaker path, with its two playback streams on `subgraph-stream-vol-pull-playback.m4`. Built from armada's source unchanged, these macros give armada's binary byte for byte |

Built here, the RG 55G1, Retroid Pocket Classic and Air X binaries are byte-identical to the ones they
replace. The Odin 2, Thor and SM8750 ones lose tokens 204 and 205 (per-module port counts, deprecated and
never read by the kernel, which audioreach-topology dropped in `7ce8492`), and the SM8550-APS one and
`ayaneo-ps2/SM8650-APS2` (against linux-firmware's copy) gain their DisplayPort stream name. Nothing else
differs.
