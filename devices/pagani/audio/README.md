# OnePlus 13T (pagani) audio (offline draft)

Offline Phonewave draft for the OnePlus 13T (`pagani`, SM8750) audio. It has
not been built into an image, booted or probed on hardware, and no generated
topology binary is committed. The kernel side is `linux-perpetua`
`wip/pagani-audio` (`c3dae60c8`, DTS from `4e6f7d1c0`), with sound card model
`OnePlus-Pagani` and the links `Secondary MI2S Playback`, `WCD Playback`,
`WCD Capture`, `VA Capture` in
`arch/arm64/boot/dts/qcom/sm8750-oneplus-pagani.dts`.

## Files and install paths

| In this repository | Installed path |
| --- | --- |
| `devices/pagani/audio/topology/OnePlus-Pagani.m4` | source for the topology below |
| built topology | `/usr/lib/firmware/qcom/sm8750/OnePlus-Pagani-tplg.bin` |
| `services/audio/ucm/ucm2/Qualcomm/sm8750/OnePlus-Pagani/HiFi.conf` | `/usr/share/alsa/ucm2/Qualcomm/sm8750/OnePlus-Pagani/HiFi.conf` |
| `services/audio/ucm/ucm2/conf.d/sm8750/OnePlus-Pagani.conf` | `/usr/share/alsa/ucm2/conf.d/sm8750/OnePlus-Pagani.conf` |

The shared WirePlumber rule
`image/rootfs/usr/share/wireplumber/wireplumber.conf.d/51-phone-audio.conf`
now also matches `alsa_card.OnePlus-Pagani` so PipeWire uses its software
volume path, as for `OnePlus-Pad3`. The UCM package copies all of `ucm2/`
(`image/recipes/alsa-ucm-phonewave`), so no per-device recipe change is
needed. `devices/pagani/device.toml` and `devices/pagani/boot/tail/` are
deliberately untouched here (owned by the device-scaffold stream).

## Card name and topology path

The DTS sound node has `model = "OnePlus-Pagani"` and
`compatible = "qcom,sm8750-sndcard", "qcom,sm8450-sndcard"`. The sm8750
machine data in `sound/soc/qcom/sc8280xp.c` sets `driver_name = "sm8750"`,
and `sound/soc/qcom/qdsp6/topology.c` asks for
`qcom/<driver_name>/<card name>-tplg.bin`, i.e.
`qcom/sm8750/OnePlus-Pagani-tplg.bin`. `qcom_snd_parse_of()` in
`sound/soc/qcom/common.c` takes the card name from `model`; the UCM directory
is therefore `Qualcomm/sm8750/OnePlus-Pagani/` with
`conf.d/sm8750/OnePlus-Pagani.conf`, matching the Pad 3 layout.

## PCM mapping

The q6apm FE uses `use_dai_pcm_id` (`sound/soc/qcom/qdsp6/q6apm-dai-driver.c`
and `q6apm-lpass-dais.c`), so the PCM device number is the front-end DAI id
(`FRONTEND_DAI_MULTIMEDIA1..5` are 0..4).

| PCM | FE stream / DAI id | Direction | Back-end (DTS CPU DAI) | Topology format | UCM device |
| --- | --- | --- | --- | --- | --- |
| `hw,0` | `FRONTEND_DAI_MULTIMEDIA1` (0) | playback | `SECONDARY_MI2S_RX` (`Secondary MI2S Playback`) | stream `S16_LE` -> device `S32_LE` via MFC, 48 kHz, 2 ch, I2S secondary, data line SD1 by default | `Speaker` |
| `hw,1` | `FRONTEND_DAI_MULTIMEDIA2` (1) | playback | `RX_CODEC_DMA_RX_0` (DTS link `WCD Playback`) | `S16_LE`, 48 kHz, 2 ch, codec DMA RX0 | `Headphones` |
| `hw,2` | `FRONTEND_DAI_MULTIMEDIA3` (2) | capture | `TX_CODEC_DMA_TX_3` (DTS link `WCD Capture`) | `S16_LE`, 48 kHz, 1-2 ch, codec DMA TX3 | `Mic1`, `Headset` (split to mono ch 0, hardware is stereo) |
| `hw,3` | none | — | no MultiMedia4 stream/back-end | — | — |
| `hw,4` | `FRONTEND_DAI_MULTIMEDIA5` (4) | capture | `VA_CODEC_DMA_TX_0` (DTS link `VA Capture`) | `S16_LE`, 16-48 kHz, 1-2 ch, codec DMA VA TX0 | not exposed yet |

The topology endpoint names are the kernel back-end DAI stream names:
`Secondary MI2S Playback` (`q6dsp-lpass-ports.c` MI2S name),
`RX_CODEC_DMA_RX_0 Playback`, `TX_CODEC_DMA_TX_3 Capture` and
`VA_CODEC_DMA_TX_0 Capture` (the `Q6AFE_CDC_DMA_*_DAI` macros). The DTS
`link-name`s for the WCD links are `WCD Playback` / `WCD Capture`; the
machine links still match the same CPU DAI ids.

## Build

From the repository root, using Phonewave's AudioReach macros in
`services/audio/topology`:

```sh
m4 -I services/audio/topology \
    devices/pagani/audio/topology/OnePlus-Pagani.m4 \
    > /tmp/OnePlus-Pagani.conf
alsatplg -c /tmp/OnePlus-Pagani.conf -o /tmp/OnePlus-Pagani-tplg.bin
```

Install the result as `/usr/lib/firmware/qcom/sm8750/OnePlus-Pagani-tplg.bin`
(for NixOS, a firmware package/initrd entry, not Phonewave's Arch packaging).

The secondary MI2S data line is configurable at build time; the default is
`SD_LINE_IDX_I2S_SD1` (gpio124, as in the dodge/erhai references):

```sh
m4 -I services/audio/topology -D SPEAKER_SD_LINE=SD_LINE_IDX_I2S_SD0 \
    devices/pagani/audio/topology/OnePlus-Pagani.m4 \
    > /tmp/OnePlus-Pagani-sd0.conf
```

The four "undefined sink/source widget/stream" messages from `alsatplg`
for `Secondary MI2S Playback`, `RX_CODEC_DMA_RX_0 Playback`,
`TX_CODEC_DMA_TX_3 Capture` and `VA_CODEC_DMA_TX_0 Capture` are expected:
those are kernel-created back-end DAI widgets, not topology widgets, exactly
as in the erhai build.

## UCM2 draft

`HiFi.conf` exposes `Speaker` (`hw,0`), `Headphones` (`hw,1`), `Mic1` and
`Headset` (`hw,2`, mono sources split from the stereo capture PCM with
`SplitPCMDevice Device 2`). It turns on the three HiFi mixers in the verb:
`SECONDARY_MI2S_RX Audio Mixer MultiMedia1`,
`RX_CODEC_DMA_RX_0 Audio Mixer MultiMedia2` and
`MultiMedia3 Mixer TX_CODEC_DMA_TX_3`. There is no `Voice Call` verb and no
VA capture device.

- `Speaker`: only the ADSP stream gain is set (`stream0.vol_ctrl0 ... 2048`,
  -12 dB; the topology caps that control at 4096 = -6 dB). The in-tree
  `tfa987x` driver has no mixer controls at all.
- `Headphones`: the stock `headphones` control sequence translated to the
  in-tree names (`RX_HPH PWR Mode LOHIFI`, `RX HPH Mode CLS_H_HIFI`,
  `RX_MACRO RX0/1 MUX AIF1_PB`, `RX INT0/1_1 MIX1 INP0 RX0/RX1`,
  `RX INT0/1 DEM MUX CLSH_DSM_OUT`, `RX_RX0/1 Digital Volume 82`,
  `HPHL/HPHR_COMP Switch`, `HPHL/HPHR Switch`, `CLSH Switch`,
  `HPHL/HPHR_RDAC Switch`), with the stream gain at 8192 (0 dB).
- `Headset`: AMIC2 -> ADC2, `TX1 MODE ADC_LP`, `ADC2 Volume 10`, both
  decimators on `SWR_MIC1`, `MBHC Switch 1`; `JackControl "Mic Jack"`.
- `Mic1`: AMIC5 -> ADC4, `TX3 MODE ADC_HIFI`, `ADC4 Volume 0`, both
  decimators on `SWR_MIC3`, both `TX_DEC0/1 Volume 84`; split to mono ch 0.

The capture controls in `HiFi.conf` use `SWR_MIC3`/`SWR_MIC1` rather than
stock's vendor `SWR_MIC4`/`SWR_MIC5`/`SWR_MIC9`: the DT routes
`ADC4_OUTPUT` to `TX SWR_INPUT3` and `ADC2_OUTPUT` to `TX SWR_INPUT1`, and
the active LPASS v9_2 tx-macro names those inputs `SWR_MIC3`/`SWR_MIC1`
(`sound/soc/codecs/lpass-tx-macro.c`). The old vendor numbering does not
exist in the in-tree enum.

All control names were checked against the current kernel sources:
`wcd939x.c` (`RX HPH Mode`, `TX0..3 MODE`, ADC muxes/switches/volumes,
`MBHC Switch`, HPH/CLSH/COMP/RDAC switches), `lpass-rx-macro.c`
(`RX_HPH PWR Mode`, `RX_MACRO RX0/1 MUX`, `RX INT*_1 MIX1 INP*`,
`RX INT* DEM MUX`, `RX_RX0/1 Digital Volume`), `lpass-tx-macro.c`
(`TX DEC0/1 MUX`, `TX SMIC MUX0/1`, `TX_DEC0/1 Volume`,
`TX_AIF1_CAP Mixer DEC0/1`) and the topology mixers generated by the m4
macros. The stream gain control IDs are truncated by ALSA's 44-byte name
limit (`... Playback Volu`), as used by the other Phonewave UCMs.

## Provenance of values

Paths under `linux-perpetua` are the `wip/pagani-audio` tree; stock values
were checked against the stock 2.400 firmware extract (provenance details are
kept outside this repository).

| Value / choice | Source | Status |
| --- | --- | --- |
| Card `OnePlus-Pagani`, driver_name `sm8750`, tplg path `qcom/sm8750/OnePlus-Pagani-tplg.bin` | `sm8750-oneplus-pagani.dts:143-148`; `sound/soc/qcom/sc8280xp.c:816-852`; `sound/soc/qcom/common.c:183-194,249-319`; `sound/soc/qcom/qdsp6/topology.c:1860-1884` | driver/DTS confirmed; not run |
| DTS links and DAI ids: `SECONDARY_MI2S_RX`, `RX_CODEC_DMA_RX_0`, `TX_CODEC_DMA_TX_3`, `VA_CODEC_DMA_TX_0`; `q6apmbedai` bclk on `dai@12` | `sm8750-oneplus-pagani.dts:143-229,1120-1129`; backend stream names `sound/soc/qcom/qdsp6/q6dsp-lpass-ports.c:46-79,418,663-673`; PCM id rule `q6apm-dai-driver.c:1252`, `q6apm-lpass-dais.c:467-470` | DTS/driver confirmed; topology not run |
| Topology subgraph/container/module instance IDs 0x4001..0x4009 and 0x6001..0x6091 | Phonewave allocation convention from `devices/erhai/audio/topology/OnePlus-Pad3-tdm.m4` and `devices/nx809j/audio/topology/Nubia-NX809J.m4`; uniqueness checked in generated conf | inferred allocation, not hardware value |
| Speaker front end `S16_LE`, device `S32_LE` via MFC, 48 kHz, 2 ch | `devices/roadstr/audio/Motorola-Edge70.m4` stream/device split; stock 2.400 `backend_conf.xml` MI2S-LPAIF-RX-SECONDARY 48000/2ch/32-bit | stock confirmed; MFC reference; unverified on hardware |
| Speaker TFA9873 `firmware-name = "tfa98xx.cnt"`, profiles `speaker`/`speakerR`, slots 0/1, 2 x 32-bit TDM, boost/profile fields | stock 2.400 `odm/firmware/tfa98xx.cnt` sha256 `8574cf32...0a4e` device descriptors and profiles (decoded by `linux-perpetua` `tfa987x.c` container parser); DT `sm8750-oneplus-pagani.dts` | stock confirmed; loaded from local firmware, blob not in git; hardware verification pending |
| Speaker protection graph: `MFC -> SAL -> TFADSP_RX -> NLC -> I2S_SINK`, sense `I2S_SOURCE(SD0) -> LOG -> SENSE -> TFADSP_TX`, IDs/IIDs/control link/intent | stock 2.400 `odm/etc/acdbdata/acdb_cal.acdb` subgraphs `0xB0000002`/`0xB00000D5`; stock ODM `libtfadsp_sb5_5_rx.so`, `libtfadsp_sb5_5_tx.so`, `nlc_bgth_v1_5.so`; `TFADSP_*_CFG` generated by `services/audio/voicegen/acdbcal.py` at build time | stock confirmed; private `.so`/ACDB provided by local requireFile, not in git; hardware verification pending |
| Speaker stream gain cap 4096 (-6 dB), UCM initial 2048 (-12 dB) | Phonewave `devices/pong/audio/Nothing-Phone-2.m4` (TFA9873, cap 4096) and its UCM (`stream0 ... 2048`); protection graph now modeled on stock but not yet hardware-validated | reference + safety choice, not pagani stock |
| Speaker I2S backend, interface secondary, `SD_LINE_IDX_I2S_SD1` default | `services/audio/topology/audioreach/subgraph-device-i2s-playback.m4`; TFA I2S reference `devices/pong/audio/Nothing-Phone-2.m4`; dodge/erhai lane 1 (gpio124) reference | **inferred/unverified**; SD0 (gpio122) is the alternative, selectable with `-D SPEAKER_SD_LINE=SD_LINE_IDX_I2S_SD0` |
| TFA9873 reset/supply/I2C/slot topology nodes | `sm8750-oneplus-pagani.dts:1092-1114`; stock `dtbo-fdt0.dts:20632-20663` and `pagani-24821-audio-sun-overlay.dtsi:135-173`; `tfa987x.c` | stock/DTS confirmed (driver probe/revision unverified) |
| WCD `RX_CODEC_DMA_RX_0` playback format `S16_LE` 48 kHz 2 ch | `devices/erhai/audio/topology/OnePlus-Pad3-tdm.m4:67-70`; `subgraph-device-codec-dma-playback.m4`; supported by `topology.c:1172-1193` and `lpass-rx-macro.c` | reference/mainline supported; not verified |
| WCD `TX_CODEC_DMA_TX_3` capture `S16_LE` 48 kHz 1-2 ch | `devices/erhai/audio/topology/OnePlus-Pad3-tdm.m4:71-74`; `subgraph-device-codec-dma-capture.m4`; `q6dsp-lpass-ports.c` `Q6AFE_CDC_DMA_TX_DAI` | reference/mainline supported; not verified |
| VA `VA_CODEC_DMA_TX_0` capture `S16_LE` 16-48 kHz 1-2 ch | `devices/erhai/audio/topology/OnePlus-Pad3-tdm.m4:79-82`; DTS `va-dai-link` `sm8750-oneplus-pagani.dts:214-228` (no `qcom,lpi-capture`) | reference; unverified, UCM not exposed |
| WCD playback stream gain cap 8192 (0 dB) | `devices/erhai/audio/topology/OnePlus-Pad3-tdm.m4:41,48-50`; UCM `OnePlus-Pad3/HiFi.conf:170` | reference |
| Mixer/route kcontrol names (`SECONDARY_MI2S_RX Audio Mixer MultiMedia1`, `RX_CODEC_DMA_RX_0 Audio Mixer MultiMedia2`, `MultiMedia3 Mixer TX_CODEC_DMA_TX_3`, stream volume IDs) | Generated by `services/audio/topology/util/mixer.m4`, `util/route.m4`, `audioreach/module_vol_ctrl_capped.m4`; same pattern as erhai Pad3 UCM | generated/verified in conf |
| Headphones controls/values (LOHIFI, CLS_H_HIFI, AIF1_PB, RX_RX0/1 82, compander/RDAC switches) | `wcd939x.c:2592-2650` and `1644-1673`; `lpass-rx-macro.c:2993-3100,3148-3270`; stock 2.400 `mixer_paths.xml` `headphones` path 794-813; erhai UCM `OnePlus-Pad3/HiFi.conf:169-201` | names from in-tree drivers; values stock/reference; `CLS_H_HIFI` only exists in the WCD9395 enum (`wcd939x.c:1625-1660`), variant unconfirmed |
| Headset mic controls/values (AMIC2/ADC2, ADC_LP, ADC2 Volume 10, DEC 84, MBHC Switch) | stock `mixer_paths.xml` `amic2` 270-282 and `headset-mic` 842-846; in-tree names `wcd939x.c:2592-2650`, `1735-1795`; `lpass-tx-macro.c:2145-2205`; routing `sm8750-oneplus-pagani.dts:157-160`; erhai UCM `Headset` | values stock confirmed; `SWR_MIC1` derived from DT+v9_2 enum, play/record unverified |
| Mic1 controls/values (AMIC5/ADC4, ADC_HIFI, ADC4 Volume 0, DEC 84) | stock `mixer_paths.xml` `handset-mic` 610-633; in-tree names `wcd939x.c:2592-2650,1735-1795`; `lpass-tx-macro.c:1952-2020,2145-2205`; routing `sm8750-oneplus-pagani.dts:157-160`; erhai UCM `Mic1` | values stock confirmed; mainline both decimators SWR_MIC3, unverified; stock also routes AMIC1/ADC1 on DEC0 (omitted) |
| Split PCM / mono capture source | `alsa-ucm-conf` `common/pcm/split.conf`; `services/audio/ucm/ucm2/Qualcomm/sm8750/OnePlus-Pad3/HiFi.conf:38-51,287-294`; `Device 2` added because the capture FE is `hw,2` | reference; not run |
| WirePlumber software volume | `image/rootfs/usr/share/wireplumber/wireplumber.conf.d/51-phone-audio.conf` (Pad 3 pattern; `api.alsa.soft-mixer = true`, description Built-in Audio) | config change; not run |

## Known risks / TODOs before hardware

1. **No AudioReach audio PD heap**: `adsprpcd audiopd adsp` must run before
   `q6apm`/the card loads so FastRPC allocates the audio PD heap; r21 only had
   FastRPC compute-cb. There is no Phonewave/NixOS service for
   `adsprpcd audiopd` in this repository yet. Without it APM/SPF commands may
   time out even with a valid topology.
2. **No Type-C role-switch/connector**: pagani's `pmic_glink` has no
   connector/role-switch, so `wcd_usbss` never receives attach/orientation
   events and the MBHC may not report a USB-C headset. `Headphones`/`Headset`
   are drafted with `Headphone Jack`/`Mic Jack`, but will not be usable until
   the Type-C event chain is added.
3. **Secondary MI2S data line SD0 vs SD1 is unconfirmed**: default SD1
   (gpio124, dodge/erhai reference); SD0 (gpio122) is the inferred
   alternative. Test both topology variants at low volume before changing
   anything else; do not assume the stock 32-bit graph's lane mapping.
4. **32-bit stock backend**: stock `MI2S-LPAIF-RX-SECONDARY` is 48 kHz,
   2 ch, 32-bit (`backend_conf.xml`) and `tfa98xx.cnt` is 2x32-bit slot.
   The kernel `tfa987x` driver now loads the container (device + profile
   bitfield lists, 32-bit TDM) and the topology converts the S16_LE stream
   to S32_LE with an MFC. Verify `TFA9873 revision`, container load log and
   actual audio on hardware; keep the SD0/SD1 check.
5. **ADSP speaker protection graph draft**: the topology now follows stock's
   pagani graph with SAL, TFADSP_RX, NLC, the SD0 sense path (SENSE module
   + TFADSP_TX) and ACDB-generated module configurations. The private
   `libtfadsp_sb5_5_{rx,tx}.so`/`nlc_bgth_v1_5.so` and `odm/etc/acdbdata/
   acdb_cal.acdb` are installed through local requireFile inputs, not in
   git. Topology caps stream gain at -6 dB and UCM starts at -12 dB until
   this protection path is hardware-validated; keep bring-up test levels low
   and short.
6. **TFA channel/slot ownership**: 0x34 = slot 0 (top), 0x35 = slot 1
   (bottom) from stock `tfa_channel`/container; left/right and physical
   speaker mapping need listening tests. `tfa987x` has no per-amp DAPM
   control to isolate one speaker without a test topology.
7. **WCD939x variant and enum names**: DTS lists `qcom,wcd9395-codec` then
   `qcom,wcd9390-codec`; the driver reads the variant from EFUSE and installs
   different control enums. `RX HPH Mode CLS_H_HIFI` is valid only for the
   WCD9395 enum (`wcd939x.c:1625-1660`); verify EFUSE/dmesg and
   `amixer controls` on hardware. If it is WCD9390, adjust that cset.
8. **Second mic / DMIC / VA not implemented**: stock `handset-mic` also
   routes AMIC1 -> ADC1 -> DEC0; this UCM only uses AMIC5/ADC4 and splits
   channel 0. DMIC routing is not in the DTS (mainline widget names differ
   from stock). VA capture has topology (hw,4) but no UCM device/controls
   (and DTS lacks `qcom,lpi-capture`); add and verify later.
9. **Header/voice**: no Voice Call verb or `qcom/sm8750/OnePlus-Pagani-voice.bin`
   profile is built; modem/call audio and `dmail` remain separate work.
10. **Firmware packaging**: make sure all stock ADSP split files
    (`qcom/sm8750/oneplus/pagani/adsp.mdt`, `adsp_dtb.mdt`, `adsp.b*`,
    `adsp_dtb.b*`) are in the firmware/initrd path and the built tplg is
    installed at `qcom/sm8750/OnePlus-Pagani-tplg.bin`; `adsprpcd` must be
    ordered before the sound modules. Do not commit generated tplg or stock
    firmware binaries.

## Validation performed (offline)

- `git diff --check`: clean.
- `m4` (GNU M4 1.4.21)
  with `-I services/audio/topology`: both default SD1 and
  `-D SPEAKER_SD_LINE=SD_LINE_IDX_I2S_SD0` generated 2268-line `.conf`
  files, exit 0, no m4 warnings/diagnostics. The default conf has
  `AR_TKN_U32_MODULE_SD_LINE_IDX "2"`; the SD0 variant has `"1"`. No
  duplicate module/subgraph/container instance IDs (32/9/9 values).
- `alsatplg` 1.2.16:
  exit 0 for both confs, producing 22092-byte tplg binaries of differing
  SHA-256. The only stderr messages are the four expected
  `undefined sink/source widget/stream` lines for the back-end DAI streams
  listed above. Outputs were written to a temporary directory only; no binary
  or firmware was added to git.
- Hardware, `alsaucm` against a live card, kernel build and on-device mixer
  writes were not run.
