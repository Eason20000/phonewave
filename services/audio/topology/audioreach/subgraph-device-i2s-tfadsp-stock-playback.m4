# SPDX-License-Identifier: BSD-3-Clause
dnl A speaker device sub-graph with NXP's TFA DSP speaker protection on the
dnl ADSP, in the stock OPLUS AudioReach chain:
dnl
dnl   Mixer -> [LOG] -> [MFC] -> [SAL] -> [TFADSP_RX] -> [NLC] -> [I2S_SINK]
dnl                                           ^ control link
dnl        [I2S_SOURCE] -> [LOG] -> [SENSE] -> [TFADSP_TX]
dnl
dnl The playback chain and the sense path are two sub-graphs in the same
dnl playback backend graph. The amplifiers send their current/voltage sense
dnl back on the other I2S data line; the sense module and the TFADSP TX module
dnl feed the TFADSP RX module over its control link. SENSE is a module built
dnl into the stock ADSP firmware (no AMDB registration) whose calibration is
dnl passed as its widget configuration. SAL is the stock limiter module; the
dnl kernel sets its runtime output width and enables its limiter, and its
dnl remaining ACDB parameters are passed as widget configuration.
dnl
dnl The phone's topology defines, before DEVICE_SG_ADD:
dnl   TFADSP_RX_ID, TFADSP_TX_ID, TFADSP_POST_ID, TFADSP_SENSE_ID
dnl   TFADSP_RX_IID, TFADSP_TX_IID, TFADSP_POST_IID, TFADSP_SENSE_IID
dnl   TFADSP_SAL_ID, TFADSP_SAL_IID
dnl   TFADSP_LINK_IID, TFADSP_LINK_INTENT
dnl   TFADSP_SENSE_SD_LINE
dnl   TFADSP_RX_AMDB, TFADSP_TX_AMDB, TFADSP_POST_AMDB
dnl   TFADSP_RX_CFG, TFADSP_TX_CFG, TFADSP_POST_CFG, TFADSP_SENSE_CFG,
dnl   TFADSP_SAL_CFG (without the output-width parameter the kernel sets)
dnl       the module configurations (services/audio/voicegen/acdbcal.py
dnl       makes them from the stock ACDB)
dnl It adds the RX module's parameter control, "TFA DSP RX Params"
dnl (SND_SOC_AR_TPLG_MODULE_PARAM_CTL).
include(`audioreach/audioreach.m4') dnl
include(`util/pcm.m4') dnl
include(`audioreach/subgraph.m4') dnl
include(`audioreach/container.m4') dnl
include(`audioreach/module_log.m4') dnl
include(`audioreach/module_mfc.m4') dnl
include(`audioreach/module_generic.m4') dnl
include(`audioreach/module_i2s.m4') dnl
include(`util/mixer.m4') dnl
dnl
undefine(`LOG_MODULE_IID') dnl
undefine(`MFC_MODULE_IID') dnl
undefine(`SAL_MODULE_IID') dnl
undefine(`I2S_MODULE_IID') dnl
undefine(`I2S_TX_MODULE_IID') dnl
undefine(`SG_INDEX') dnl
undefine(`CONTAINER_INDEX') dnl
undefine(`MOD_INDEX') dnl
undefine(`DEVICE_PERF_MODE') dnl
undefine(`DEVICE_DIRECTION') dnl
undefine(`CONT_SENARIO_ID') dnl
undefine(`CONT_CAP') dnl
undefine(`CONT_POSITION') dnl
undefine(`DEVICE_DOMAIN_ID') dnl
undefine(`CONT_STACK_SIZE') dnl
define(`DEVICE_PERF_MODE', APM_SG_PERF_MODE_LOW_LATENCY) dnl
define(`DEVICE_DIRECTION', APM_SUB_GRAPH_DIRECTION_TX) dnl
define(`CONT_SENARIO_ID', APM_SUB_GRAPH_SID_AUDIO_PLAYBACK) dnl
define(`CONT_CAP', `ifelse(LPASS_VER_COMPAT, 110000, APM_CONTAINER_TYPE_ID_GC, APM_CONTAINER_CAP_ID_EP)') dnl
define(`CONT_POSITION', APM_CONT_GRAPH_POS_STREAM) dnl
define(`DEVICE_DOMAIN_ID', APM_PROC_DOMAIN_ID_ADSP) dnl
define(`CONT_STACK_SIZE', 8192) dnl
dnl
define(`LOG_MODULE_IID', eval(MOD_IID_START)) dnl
define(`MFC_MODULE_IID', eval(MOD_IID_START + 1)) dnl
define(`SAL_MODULE_IID', TFADSP_SAL_IID) dnl
define(`I2S_MODULE_IID', eval(MOD_IID_START + 2)) dnl
define(`LOG_TX_MODULE_IID', eval(MOD_IID_START + 3)) dnl
define(`I2S_TX_MODULE_IID', eval(MOD_IID_START + 4)) dnl
ifdef(`TFADSP_SENSE_SG_OFFSET', , `define(`TFADSP_SENSE_SG_OFFSET', `4')')dnl
define(`SG_INDEX', 1) dnl
define(`CONTAINER_INDEX', 1) dnl
define(`MOD_INDEX', 1) dnl
dnl
dnl The control link's tokens (include/uapi/sound/snd_ar_tokens.h).
SectionVendorTokens."tfadsp_link_tokens" {
        AR_TKN_U32_CONTROL_LINK_IID "50"
        AR_TKN_U32_CONTROL_LINK_PEER1_MOD_IID "51"
        AR_TKN_U32_CONTROL_LINK_PEER1_MOD_PORT_ID "52"
        AR_TKN_U32_CONTROL_LINK_PEER2_MOD_IID "53"
        AR_TKN_U32_CONTROL_LINK_PEER2_MOD_PORT_ID "54"
        AR_TKN_U32_CONTROL_LINK_INTENT0 "55"
}

AR_SUBGRAPH(SG_INDEX, DEVICE_DAI_ID, SG_IID_START, DEVICE_PERF_MODE, DEVICE_DIRECTION, CONT_SENARIO_ID)
AR_CONTAINER(CONTAINER_INDEX, CONT_IID_START, CONT_CAP, CONT_STACK_SIZE, CONT_POSITION, DEVICE_DOMAIN_ID)

AR_MODULE_LOG(1, SG_INDEX, CONTAINER_INDEX, LOG_MODULE_IID, 1, 1, 1, 2, 0x00001586, 0x00000d00, 0, MFC_MODULE_IID)
AR_MODULE_MFC(MOD_INDEX, SG_INDEX, CONTAINER_INDEX, MFC_MODULE_IID, 1, 1, 1, 2, SAL_MODULE_IID)
AR_MODULE_GENERIC_CFG(MOD_INDEX, sal, SG_INDEX, CONTAINER_INDEX,
	TFADSP_SAL_ID, SAL_MODULE_IID, 22, 1, 1, 2, TFADSP_RX_IID, TFADSP_SAL_CFG)

SectionVendorTuples."NAME_PREFIX.tfadsp_rx1_tuples" {
        tokens "audioreach_tokens"

        tuples."word.u32_data" {
                AR_TKN_U32_MODULE_INSTANCE_ID STR(TFADSP_RX_IID)
                AR_TKN_U32_MODULE_ID STR(TFADSP_RX_ID)
                AR_TKN_U32_MODULE_MAX_IP_PORTS "1"
                AR_TKN_U32_MODULE_MAX_OP_PORTS "1"
                AR_TKN_U32_MODULE_SRC_OP_PORT_ID "1"
                AR_TKN_U32_MODULE_DST_IN_PORT_ID "2"
                AR_TKN_U32_MODULE_SRC_INSTANCE_ID STR(TFADSP_RX_IID)
                AR_TKN_U32_MODULE_DST_INSTANCE_ID STR(TFADSP_POST_IID)
        }
}

SectionData."NAME_PREFIX.tfadsp_rx1_data" {
        tuples "NAME_PREFIX.tfadsp_rx1_tuples"
}

dnl The RX and TX modules talk over their control ports 0x80000000; the RX
dnl module's widget declares the link, which the DSP makes when the sense
dnl sub-graph opens.
SectionVendorTuples."NAME_PREFIX.tfadsp_link_tuples" {
        tokens "tfadsp_link_tokens"

        tuples."word.u32_data" {
                AR_TKN_U32_CONTROL_LINK_IID STR(TFADSP_LINK_IID)
                AR_TKN_U32_CONTROL_LINK_PEER1_MOD_IID STR(TFADSP_TX_IID)
                AR_TKN_U32_CONTROL_LINK_PEER1_MOD_PORT_ID "0x80000000"
                AR_TKN_U32_CONTROL_LINK_PEER2_MOD_IID STR(TFADSP_RX_IID)
                AR_TKN_U32_CONTROL_LINK_PEER2_MOD_PORT_ID "0x80000000"
                AR_TKN_U32_CONTROL_LINK_INTENT0 STR(TFADSP_LINK_INTENT)
        }
}

SectionData."NAME_PREFIX.tfadsp_link_data" {
        tuples "NAME_PREFIX.tfadsp_link_tuples"
}

SectionData."NAME_PREFIX.tfadsp_rx1_amdb" {
        words "TFADSP_RX_AMDB"
}

SectionData."NAME_PREFIX.tfadsp_rx1_cfg" {
        words "TFADSP_RX_CFG"
}

SectionWidget."NAME_PREFIX.tfadsp_rx1" {
        index STR(MOD_INDEX)
        type "buffer"
        no_pm "true"
        subseq "10"
        data [
                "NAME_PREFIX.sub_graph1_data"
                "NAME_PREFIX.container1_data"
                "NAME_PREFIX.tfadsp_rx1_data"
                "NAME_PREFIX.tfadsp_link_data"
                "NAME_PREFIX.tfadsp_rx1_amdb"
                "NAME_PREFIX.tfadsp_rx1_cfg"
        ]
}

SectionVendorTuples."NAME_PREFIX.tfadsp_post1_tuples" {
        tokens "audioreach_tokens"

        tuples."word.u32_data" {
                AR_TKN_U32_MODULE_INSTANCE_ID STR(TFADSP_POST_IID)
                AR_TKN_U32_MODULE_ID STR(TFADSP_POST_ID)
                AR_TKN_U32_MODULE_MAX_IP_PORTS "1"
                AR_TKN_U32_MODULE_MAX_OP_PORTS "1"
                AR_TKN_U32_MODULE_SRC_OP_PORT_ID "1"
                AR_TKN_U32_MODULE_DST_IN_PORT_ID "2"
                AR_TKN_U32_MODULE_SRC_INSTANCE_ID STR(TFADSP_POST_IID)
                AR_TKN_U32_MODULE_DST_INSTANCE_ID STR(I2S_MODULE_IID)
        }
}

SectionData."NAME_PREFIX.tfadsp_post1_data" {
        tuples "NAME_PREFIX.tfadsp_post1_tuples"
}

SectionData."NAME_PREFIX.tfadsp_post1_amdb" {
        words "TFADSP_POST_AMDB"
}

SectionData."NAME_PREFIX.tfadsp_post1_cfg" {
        words "TFADSP_POST_CFG"
}

SectionWidget."NAME_PREFIX.tfadsp_post1" {
        index STR(MOD_INDEX)
        type "buffer"
        no_pm "true"
        subseq "10"
        data [
                "NAME_PREFIX.sub_graph1_data"
                "NAME_PREFIX.container1_data"
                "NAME_PREFIX.tfadsp_post1_data"
                "NAME_PREFIX.tfadsp_post1_amdb"
                "NAME_PREFIX.tfadsp_post1_cfg"
        ]
}

AR_MODULE_I2S_RX(MOD_INDEX, SG_INDEX, CONTAINER_INDEX, I2S_MODULE_IID,
	1, 0, 1, 0, DEVICE_INTF_TYPE, DEVICE_INTF_INDEX, DEVICE_DATA_FORMAT,
	DEVICE_SD_LINE_IDX, `DEVICE_NAME', NONE_IID)

dnl The RX module's parameter control: set and query its parameters, the
dnl TFA DSP messages through its command parameter and their replies.
SectionVendorTuples."NAME_PREFIX.tfadsp_rx1_param_tuples" {
        tokens "audioreach_tokens"

        tuples."word.u32_data" {
                AR_TKN_U32_MODULE_INSTANCE_ID STR(TFADSP_RX_IID)
        }
}

SectionData."NAME_PREFIX.tfadsp_rx1_param_data" {
        tuples "NAME_PREFIX.tfadsp_rx1_param_tuples"
}

SectionControlBytes."TFA DSP RX Params" {
        index STR(MOD_INDEX)
        base "0"
        num_regs "4096"
        mask "0xff"
        max "4096"
        access [
                tlv_read
                tlv_write
                tlv_callback
        ]
        ops."ctl" {
                info "bytes"
                get "258"
                put "258"
        }
        extops."extctl" {
                get "258"
                put "258"
        }
        data [
                "NAME_PREFIX.tfadsp_rx1_param_data"
        ]
}

dnl The sense path: its own sub-graph and container in the same graph.
AR_SUBGRAPH(2, DEVICE_DAI_ID, eval(SG_IID_START + TFADSP_SENSE_SG_OFFSET), DEVICE_PERF_MODE, APM_SUB_GRAPH_DIRECTION_TX, APM_SUB_GRAPH_SID_AUDIO_RECORD)
AR_CONTAINER(2, eval(CONT_IID_START + TFADSP_SENSE_SG_OFFSET), CONT_CAP, CONT_STACK_SIZE, APM_CONT_GRAPH_POS_GLOBAL_DEV, DEVICE_DOMAIN_ID)

dnl The I2S source is no capture endpoint of its own: a buffer widget the
dnl playback graph carries.
SectionVendorTuples."NAME_PREFIX.i2s_tx1_tuples" {
        tokens "audioreach_tokens"

        tuples."word.u32_data" {
                AR_TKN_U32_MODULE_INSTANCE_ID STR(I2S_TX_MODULE_IID)
                AR_TKN_U32_MODULE_ID STR(MODULE_ID_I2S_SOURCE)
                AR_TKN_U32_MODULE_MAX_IP_PORTS "0"
                AR_TKN_U32_MODULE_MAX_OP_PORTS "1"
                AR_TKN_U32_MODULE_SRC_OP_PORT_ID "1"
                AR_TKN_U32_MODULE_DST_IN_PORT_ID "2"
                AR_TKN_U32_MODULE_SRC_INSTANCE_ID STR(I2S_TX_MODULE_IID)
                AR_TKN_U32_MODULE_DST_INSTANCE_ID STR(LOG_TX_MODULE_IID)
                AR_TKN_U32_MODULE_HW_IF_TYPE STR(DEVICE_INTF_TYPE)
                AR_TKN_U32_MODULE_HW_IF_IDX STR(DEVICE_INTF_INDEX)
                AR_TKN_U32_MODULE_FMT_DATA STR(DEVICE_DATA_FORMAT)
                AR_TKN_U32_MODULE_SD_LINE_IDX STR(TFADSP_SENSE_SD_LINE)
        }
}

SectionData."NAME_PREFIX.i2s_tx1_data" {
        tuples "NAME_PREFIX.i2s_tx1_tuples"
}

SectionWidget."NAME_PREFIX.i2s_tx1" {
        index STR(MOD_INDEX)
        type "buffer"
        no_pm "true"
        subseq "10"
        data [
                "NAME_PREFIX.sub_graph2_data"
                "NAME_PREFIX.container2_data"
                "NAME_PREFIX.i2s_tx1_data"
        ]
}


AR_MODULE_LOG(2, 2, 2, LOG_TX_MODULE_IID, 1, 1, 1, 2, 0x00001586, 0x00000e07, 0, TFADSP_SENSE_IID)
AR_MODULE_GENERIC_CFG(MOD_INDEX, tfadsp_sense, 2, 2,
	TFADSP_SENSE_ID, TFADSP_SENSE_IID, 1, 1, 1, 2, TFADSP_TX_IID, TFADSP_SENSE_CFG)

SectionVendorTuples."NAME_PREFIX.tfadsp_tx1_tuples" {
        tokens "audioreach_tokens"

        tuples."word.u32_data" {
                AR_TKN_U32_MODULE_INSTANCE_ID STR(TFADSP_TX_IID)
                AR_TKN_U32_MODULE_ID STR(TFADSP_TX_ID)
                AR_TKN_U32_MODULE_MAX_IP_PORTS "1"
                AR_TKN_U32_MODULE_MAX_OP_PORTS "0"
                AR_TKN_U32_MODULE_SRC_INSTANCE_ID STR(TFADSP_TX_IID)
        }
}

SectionData."NAME_PREFIX.tfadsp_tx1_data" {
        tuples "NAME_PREFIX.tfadsp_tx1_tuples"
}

SectionData."NAME_PREFIX.tfadsp_tx1_amdb" {
        words "TFADSP_TX_AMDB"
}

SectionData."NAME_PREFIX.tfadsp_tx1_cfg" {
        words "TFADSP_TX_CFG"
}

SectionWidget."NAME_PREFIX.tfadsp_tx1" {
        index STR(MOD_INDEX)
        type "buffer"
        no_pm "true"
        subseq "10"
        data [
                "NAME_PREFIX.sub_graph2_data"
                "NAME_PREFIX.container2_data"
                "NAME_PREFIX.tfadsp_tx1_data"
                "NAME_PREFIX.tfadsp_tx1_amdb"
                "NAME_PREFIX.tfadsp_tx1_cfg"
        ]
}

SectionGraph."NAME_PREFIX.1 MIXER_PREFIX Graph" {
        index STR(MOD_INDEX)
        lines [
                "NAME_PREFIX.logger1, , MIXER_PREFIX Audio Mixer"
                "NAME_PREFIX.mfc1, , NAME_PREFIX.logger1"
                "NAME_PREFIX.sal1, , NAME_PREFIX.mfc1"
                "NAME_PREFIX.tfadsp_rx1, , NAME_PREFIX.sal1"
                "NAME_PREFIX.tfadsp_post1, , NAME_PREFIX.tfadsp_rx1"
                "NAME_PREFIX.i2s_rx1, , NAME_PREFIX.tfadsp_post1"
                "DEVICE_NAME MI2S Playback, , NAME_PREFIX.i2s_rx1"
                "NAME_PREFIX.tfadsp_tx1, , NAME_PREFIX.tfadsp_sense1"
                "NAME_PREFIX.tfadsp_sense1, , NAME_PREFIX.logger2"
                "NAME_PREFIX.logger2, , NAME_PREFIX.i2s_tx1"
        ]
}
