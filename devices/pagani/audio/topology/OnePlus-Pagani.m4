# SPDX-License-Identifier: BSD-3-Clause
# Copyright, Linaro Ltd, 2023
#
# OnePlus 13T ("pagani", SM8750): draft AudioReach topology for the sound card
# "OnePlus-Pagani" (driver_name sm8750), so the machine driver asks for
# qcom/sm8750/OnePlus-Pagani-tplg.bin.
#
# Streams, in the kernel's PCM order (FRONTEND_DAI_MULTIMEDIA1..5 = 0..4):
#   hw,0 = MultiMedia1 playback (stereo, 48 kHz) -> SECONDARY_MI2S_RX.
#          The two TFA9873 amplifiers (i2c_hub_4 0x34 slot 0, 0x35 slot 1)
#          are driven by sound/soc/codecs/tfa987x.c, which only does
#          S16_LE, 48 kHz and two 16-bit slots ("Frame of two 16-bit slots;
#          play the configured slot, sense nothing"). Stock's
#          backend_conf.xml has MI2S-LPAIF-RX-SECONDARY at 48 kHz, 2 ch,
#          32-bit and loads tfa98xx.cnt with speaker protection and I/V
#          feedback; this topology deliberately follows the mainline 16-bit
#          path instead. The stream gain follows the 0 dB = 8192 scale;
#          the topology allows full scale for usability on pagani, while the
#          UCM starts at -6 dB (4096) because the mainline driver has no
#          speaker protection or TFA gain control.
#          Which secondary MI2S data line reaches the amplifiers is not
#          confirmed (SD0 gpio122 inferred, SD1 gpio124 used by dodge/erhai
#          references): default SD1, override with
#          -D SPEAKER_SD_LINE=SD_LINE_IDX_I2S_SD0.
#   hw,1 = MultiMedia2 playback (stereo, 48 kHz) -> RX_CODEC_DMA_RX_0, the
#          WCD939x HPH outputs on the USB-C headset (DTS "WCD Playback").
#          Stream gain is capped at 8192 (0 dB), as on the Pad 3.
#   hw,2 = MultiMedia3 capture (1-2 ch, 48 kHz) <- TX_CODEC_DMA_TX_3, the
#          WCD939x AMIC path (DTS "WCD Capture").
#   hw,3 = unused: there is no MultiMedia4 stream.
#   hw,4 = MultiMedia5 capture (1-2 ch, 16-48 kHz) <- VA_CODEC_DMA_TX_0, the
#          WCD939x VA path (DTS "VA Capture"). The UCM profile does not
#          expose it yet.
#
# No voice graph/profile is provided.
include(`audioreach/audioreach.m4')
include(`audioreach/stream-subgraph.m4')
include(`audioreach/device-subgraph.m4')
include(`util/route.m4')
include(`util/mixer.m4')
include(`audioreach/tokens.m4')
dnl
ifdef(`SPEAKER_SD_LINE', , `define(`SPEAKER_SD_LINE', `SD_LINE_IDX_I2S_SD1')')dnl
dnl
dnl ---- streams ----------------------------------------------------------
dnl
dnl TFA987x has no speaker protection; allow full-scale ADSP gain so the
dnl UCM/PipeWire software volume can reach a usable range on pagani.
define(`VOL_CTRL_MAX', `8192')dnl
STREAM_SG_PCM_ADD(audioreach/subgraph-stream-vol-playback-capped.m4, FRONTEND_DAI_MULTIMEDIA1,
	`S16_LE', 48000, 48000, 2, 2,
	0x00004001, 0x00004001, 0x00006001, `110000')
dnl WCD939x HPH has codec volume controls; keep the ADSP stream at unity max.
define(`VOL_CTRL_MAX', `8192')dnl
STREAM_SG_PCM_ADD(audioreach/subgraph-stream-vol-playback-capped.m4, FRONTEND_DAI_MULTIMEDIA2,
	`S16_LE', 48000, 48000, 2, 2,
	0x00004002, 0x00004002, 0x00006010, `110000')
STREAM_SG_PCM_ADD(audioreach/subgraph-stream-capture.m4, FRONTEND_DAI_MULTIMEDIA3,
	`S16_LE', 48000, 48000, 1, 2,
	0x00004003, 0x00004003, 0x00006020, `110000')
STREAM_SG_PCM_ADD(audioreach/subgraph-stream-capture.m4, FRONTEND_DAI_MULTIMEDIA5,
	`S16_LE', 16000, 48000, 1, 2,
	0x00004005, 0x00004005, 0x00006040, `110000')
dnl
dnl ---- device back ends ------------------------------------------------
dnl
dnl Speakers: Secondary MI2S, LPAIF type, interface I2S_SECONDARY, stereo
dnl S16_LE at 48 kHz. The display name "Secondary" makes the endpoint
dnl stream_name "Secondary MI2S Playback", matching q6apmbedai's DAI.
DEVICE_SG_ADD(audioreach/subgraph-device-i2s-playback.m4, `Secondary', SECONDARY_MI2S_RX,
	`S16_LE', 48000, 48000, 2, 2,
	LPAIF_INTF_TYPE_LPAIF, I2S_INTF_TYPE_SECONDARY, SPEAKER_SD_LINE, DATA_FORMAT_FIXED_POINT,
	0x00004006, 0x00004006, 0x00006060, `SECONDARY_MI2S_RX')
dnl Headphones: WCD939x HPH over RX_CODEC_DMA_RX_0.
DEVICE_SG_ADD(audioreach/subgraph-device-codec-dma-playback.m4, `RX_CODEC_DMA_RX_0', RX_CODEC_DMA_RX_0,
	`S16_LE', 48000, 48000, 2, 2,
	LPAIF_INTF_TYPE_RXTX, CODEC_INTF_IDX_RX0, 0, DATA_FORMAT_FIXED_POINT,
	0x00004007, 0x00004007, 0x00006070)
dnl Microphones: WCD939x AMIC capture over TX_CODEC_DMA_TX_3.
DEVICE_SG_ADD(audioreach/subgraph-device-codec-dma-capture.m4, `TX_CODEC_DMA_TX_3', TX_CODEC_DMA_TX_3,
	`S16_LE', 48000, 48000, 1, 2,
	LPAIF_INTF_TYPE_RXTX, CODEC_INTF_IDX_TX3, 0, DATA_FORMAT_FIXED_POINT,
	0x00004008, 0x00004008, 0x00006080)
dnl Voice activation capture: WCD939x VA over VA_CODEC_DMA_TX_0.
DEVICE_SG_ADD(audioreach/subgraph-device-codec-dma-capture.m4, `VA_CODEC_DMA_TX_0', VA_CODEC_DMA_TX_0,
	`S16_LE', 16000, 48000, 1, 2,
	LPAIF_INTF_TYPE_VA, CODEC_INTF_IDX_TX0, 0, DATA_FORMAT_FIXED_POINT,
	0x00004009, 0x00004009, 0x00006090)
dnl
dnl ---- mixers and routes ------------------------------------------------
dnl
STREAM_DEVICE_PLAYBACK_MIXER(SECONDARY_MI2S_RX, ``SECONDARY_MI2S_RX'', ``MultiMedia1'')
STREAM_DEVICE_PLAYBACK_ROUTE(SECONDARY_MI2S_RX, ``SECONDARY_MI2S_RX Audio Mixer'', ``MultiMedia1, stream0.logger1'')
STREAM_DEVICE_PLAYBACK_MIXER(RX_CODEC_DMA_RX_0, ``RX_CODEC_DMA_RX_0'', ``MultiMedia2'')
STREAM_DEVICE_PLAYBACK_ROUTE(RX_CODEC_DMA_RX_0, ``RX_CODEC_DMA_RX_0 Audio Mixer'', ``MultiMedia2, stream1.logger1'')
STREAM_DEVICE_CAPTURE_MIXER(FRONTEND_DAI_MULTIMEDIA3, ``TX_CODEC_DMA_TX_3'')
STREAM_DEVICE_CAPTURE_ROUTE(FRONTEND_DAI_MULTIMEDIA3, ``MultiMedia3 Mixer'', ``TX_CODEC_DMA_TX_3, device120.logger1'')
STREAM_DEVICE_CAPTURE_MIXER(FRONTEND_DAI_MULTIMEDIA5, ``VA_CODEC_DMA_TX_0'')
STREAM_DEVICE_CAPTURE_ROUTE(FRONTEND_DAI_MULTIMEDIA5, ``MultiMedia5 Mixer'', ``VA_CODEC_DMA_TX_0, device110.logger1'')
