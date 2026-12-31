# OnePlus 13T (pagani)

**Offline draft / 离线草案，未实机验证，未合入上游，不含固件或私有校准。**
本目录只放 pagani 的设备事实与 Phonewave 设备数据，目标路径是
`devices/pagani/`。NixOS 打包、systemd unit、udev、D-Bus policy 和运行时
staging 脚本属于后续 `phonewave-nix` / `nixos-hardware:pagani` 接线层，不放在
这里，也不应照搬 Phonewave 的 Arch `pacman` / `rootfs/` 安装方式。

来源等级遵循 pagani-flake `docs/knowledge/provenance.md`：**stock 确认** /
**实机确认** / **上游/参考** / **推断/待验证**。stock 2.400 根目录简写为
`$STOCK=/home/eason20000/Documents/pagani-flake-tmp/mainline-bringup-20261221/stock-2.400`。

## 当前文件与来源

| 文件 | 内容 | 来源等级与依据 | 状态 |
|---|---|---|---|
| `device.toml` | `model = "OnePlus 13T"`、`chassis = "handset"`、`soc = "sm8750"`、`dtb = "qcom/sm8750-oneplus-pagani.dtb"` | **stock 确认** / 主线 DTS：`sm8750-oneplus-pagani.dts` 的 `model`、`compatible = "oneplus,pagani", "qcom,sm8750"`、`chassis-type = "handset"`；当前主线 DTB 名称见 `nix-config/hosts/ESN20-PAGANI/hardware.nix` | draft；未在 Phonewave 实机验证 |
| `device.toml` `[display]` `panel = "panel,aa594-p-7-a0020-dsc"` | 面板 compatible 字符串 | **主线代码确认**：当前 `sm8750-oneplus-pagani.dts` 的 `display_panel` compatible 与 `panel-oneplus-pagani.c` 的 `of_device_id` 完全一致 | draft；`AA594-P-7-A0020` 型号和 1216×2640 为 **stock 确认**（`hardware.md`），与主线 DTS/驱动一致 |
| `device.toml` `[display]` `resolution = [1216, 2640]` | 面板分辨率 | **stock 确认**：`hardware.md` 的 stock panel dtsi 1216×2640；主线 `panel-oneplus-pagani.c` `hdisplay/vdisplay` 同值 | draft |
| `device.toml` `[display]` `refresh_hz = [120]` | 当前主线上报的固定刷新率 | **主线代码确认**：`panel-oneplus-pagani.c` 固定 mode 的 clock 按 120 Hz 计算；**stock dfps 其他档位未验证**，不猜测填入 | draft；后续按实测/驱动 mode 表更新 |
| `device.toml` `[touch]` `controller = "syna,s3910"` | Synaptics S3910 / TouchComm on SPI4 | **stock 确认** + **实机确认**（NixOS unl0kr 触摸）：`sm8750-oneplus-pagani.dts` `touchscreen@0 compatible = "syna,s3910"`；`hardware.md` 触控章节 | draft；Phonewave 侧用户态/固件未验证 |
| `device.toml` `[haptics]` | `actuator = "PMIH0108 HAP530 LRA"`、`input_name = "qcom-spmi-haptics"` | **stock 确认**（PMIH0108 HAP530、vmax 1260 mV / LRA 5882 us）与 **实机确认**（主线 haptics 可用）；`qcom-spmi-haptics` input 名来自 `drivers/input/misc/qcom-spmi-haptics.c:1276`；DTS `compatible = "qcom,pmih0108-haptics", "qcom,spmi-haptics"` | draft；未验证 phonewave `hapticd` 配置 |
| `boot/tail/stock-firmware.conf` | stock 固件分区、release、target、required | release `Pakala.LA.1.0.r1-01218-STD.PROD-1` 来自 **stock 确认**的 `$STOCK/modem.img ::/verinfo/ver_info.txt` 的 `common`（同 `provenance/cellular.md`）；`modem = MPSS.DE.7.0-02698-PAKALA_GEN_PACK-1`；`partition=modem`、`fstype=vfat`、`folder=image` 沿用 stock `modem.img` 布局；`target=qcom/sm8750/oneplus/pagani` 与 DTS 的 ADSP/GPU/MPSS/IPA `firmware-name` 前缀一致 | draft；未在 Phonewave 上挂载/核对；未加入 `stock-firmware.sha256` |
| `boot/tail/phone.conf` | Phonewave 能力开关格式（`KEY=VALUE`，由 `image/rootfs/usr/lib/systemd/system-generators/phonewave-tail` 解析，规则在服务包的 `tail-units`） | **draft**：当前全部为注释，故意不启用任何服务：`sensors=adsp`、`audio-pd=adsp`、`modem=dmail` 均待对应服务实机验证后再放开；TEE/secure-storage/gatekeeper/keymint、ufs-boot-lpm、runtime-pm-auto 未验证，未写入 | draft；改为启用前必须确认对应 unit 已打包且实机可用 |
| `boot/tail/dmail/device.toml` | `[data]`：`rmnet_ipa0`、embedded DPM iface 1、rx 2 / tx 24、qmap v5、dl_datagrams 16、dl_datagram_size 8192、mtu_max 1492；`[ims]`：OnePlus / PKX110 / AP3A.240617.008 / release 16 / sdk 36 | **主线代码确认**（数据段结构）：`sm8750.dtsi` 的 `qcom,sm8750-ipa`/`qcom,sm8550-ipa` 匹配 `ipa_match` 的 `ipa_data_v5_5`；`ipa_data-v5.5.c` 的 `IPA_ENDPOINT_AP_MODEM_TX.endpoint_id=2`、`IPA_ENDPOINT_AP_MODEM_RX.endpoint_id=24`；qmap/聚合/DPM 字段按上游 Phonewave 设备文件模板；`[ims]` 来自 stock 2.400 `parts-extract/odm/etc/24821/build.default.prop`（`ro.product.manufacturer`、`ro.product.model`、`ro.build.id`、fingerprint `:16/`，Android 16 SDK 36） | draft；data 已在 gen32 验证（APN ctnet/HTTPS）；`[ims]`/VoLTE 未实机验证 |
| `boot/tail/hexagonrpcd/socinfo/hw_platform` | `MTP` | **stock 确认**：`$STOCK/parts-extract/odm/etc/sensor/config/pakala_mtp_*.json` 的 `config.hw_platform` 含 MTP；OnePlusOSS `pagani-24821-sun-overlay.dts`（`Sun MTP,pagani`）与 `sun-mtp-v8-overlay.dts` 平台 8=MTP | draft；实机可对照 `/sys/devices/soc0/hw_platform` |
| `boot/tail/hexagonrpcd/socinfo/platform_subtype` | `Unknown` | **上游/参考**：Phonewave `devices/barbet/boot/tail/hexagonrpcd/socinfo/platform_subtype`、`devices/vili`；未在 pagani 验证 | draft；实机核对 |
| `boot/tail/hexagonrpcd/socinfo/platform_subtype_id` | `0` | **上游/参考**：同上；dodge `sensors/prepare-root` 用 `platform_subtype=0` | draft；实机核对 |
| `boot/tail/hexagonrpcd/socinfo/platform_version` | `65536` | **上游/参考**：Phonewave barbet/vili 的 socinfo 模板 | draft；实机核对 |
| `boot/tail/hexagonrpcd/socinfo/g_hw_platform` | `MTP` | **上游/参考**：Phonewave barbet/vili 的 socinfo 模板；值本身与 stock `hw_platform` 一致，但 `g_*` 是 ADSP 期望的额外属性，未在 pagani 实机读取 | draft；实机核对 |
| `boot/tail/hexagonrpcd/socinfo/g_platform_subtype_id` | `0` | **上游/参考**：Phonewave barbet/vili 模板 | draft；实机核对 |
| `boot/tail/hexagonrpcd/socinfo/g_platform_version` | `65536` | **上游/参考**：Phonewave barbet/vili 模板 | draft；实机核对 |
| `boot/tail/steinerd/top` | `+y` | **推断/待验证**：stock BMI26x `.orient = +x,-y,-z`（`pakala_mtp_bmi26x.json`）+ pagani 竖屏面板；缺少实机轴向读数；Phonewave `services/sensors/steinerd/src/frame.rs` 默认值也是 `+y` | draft；用 `steinerctl raw accel 25` 竖持核对，不对再改 `+x`/`-x`/`-y` |

socinfo 文件和 `steinerd/top` 必须是**纯文本值**，不能加注释：`stock-sensors`
会逐文件覆盖到运行目录、steinerd 直接 `trim()` 后精确匹配 `+y/+x/-y/-x`。
来源与待验证项因此统一记在本 README。

## 刻意未写入 / 待后续工作

- **`hexagonrpcd/registry.conf`**：未放。按 sensors 模板，pagani 使用 stock
  `persist/sensors/registry/registry` 和 `factory_data`（`hexagonrpcd-stock-sensors`
  的默认复制路径），不需要 `sscregistrygen` 生成 registry；如果实机 sensor PD
  在 `SNS_REG_INIT` 断言，再评估 `registry.conf`（`platform=MTP`、`soc_id=618`
  也必须先实机确认）。
- **`hexagonrpcd/socinfo/soc_id`、`revision`**：未放。运行时由 `stock-sensors`
  从 `/sys/devices/soc0/{soc_id,revision}` 读取，不写死；stock JSON 预期
  `soc_id=618`、`revision=1.0`，实机必须核对。
- **`dmail/device.toml` `[ims]` 验证**：stock 身份已从 2.400 ODM
  `build.default.prop` 写入（OnePlus/PKX110/AP3A.240617.008/release 16/sdk 36）；
  尚未在 pagani 上实测 VoLTE/IMSA 注册，若 carrier/firmware 行为异常再回退/修正。
  `[data]` 的 IPA 2/24 来自主线 `ipa_data-v5_5`，已在 gen32 验证 APN
  `ctnet`/rmnet/HTTPS。
- **`firmware/`、`stock-firmware.sha256`、任何 ADSP/DSP/modem 二进制或
  `persist` 校准**：均不提交。固件由本地 `requireFile` 归档或运行时从手机
  只读分区提供；哈希清单等最终固件集合确定后再生成。
- **`audio/`**：已包含离线 draft，见 `devices/pagani/audio/README.md` 与
  `devices/pagani/audio/topology/OnePlus-Pagani.m4`；UCM2 在
  `services/audio/ucm/ucm2/Qualcomm/sm8750/OnePlus-Pagani/`。m4+alsatplg
  离线构建通过，但缺 `adsprpcd audiopd`、Type-C 事件链、SD0/SD1/16-bit/TFA
  调音验证，未实机。
- **`rootfs/`、`boot/build-boot.sh`、`packaging/`**：这是 NixOS 接线工作，
  不在 Phonewave Arch 设备目录里复制；见 `docs/knowledge/phonewave-wiring.md`。
- **`[boot]`（Phonewave boot 更新）**：未写。`image/boot-list` 需要 `[boot]`
  才发布 boot 更新，但 pagani NixOS 从 ESP/systemd-boot 启动，`running` /
  `bootloader` 语义未在此路线验证；将来若改用 Phonewave boot 更新再补。
- **TEE/PIN/fingerprint/keymint 配置**：未验证 pagani TEE 类型、KeyMint
  路径或指纹，`keymint.conf`/`fingerprint/` 不写。

## stock-firmware.conf 语义与 NixOS 后续包装

`image/stock-firmware` 读取的 `required` 是 `target` 目录下的相对路径；缺少
任一项会 `exit 1`。本草案要求
`adsp.mdt adsp_dtb.mdt ipa_fws.mdt modem.mdt modem_dtb.mdt`：

- 当前 r21/主线已启用 ADSP remoteproc，音频、sensors、`pmic_glink`/电量计
  都依赖 `adsp.mdt` + `adsp_dtb.mdt`（以及 `.bNN` 分段和配套 `.jsn`）。
- cellular/IPA 分支合并后，`&mpss`/`&ipa` 会请求 `modem.mdt`、
  `modem_dtb.mdt`、`ipa_fws.mdt` 及其 `.bNN`；这五个文件都在同一份已验证
  stock 2.400 `modem.img` 的 `image/` 里，一起列入 `required` 以便分区
  不完整或 release 不匹配时早失败。pre-cellular 内核虽然暂不加载
  modem/IPA，正常 stock 分区也一定包含它们。
- 整个 `image/` 目录会只读 bind 到
  `firmware/qcom/sm8750/oneplus/pagani/`，因此 `modem_pr/`、`adsps.jsn`、
  `adspua.jsn`、`battmgr.jsn` 等也会按同名可见；`modem_pr/` 供后续
  `tqftpserv` 使用。
- **NixOS 不直接执行这个脚本**：NixOS 需要 `nixos-hardware:pagani` /
  `phonewave-nix` 把同一目标路径映射为
  - initrd（早启动必需）：ADSP 全部 `.mdt/.bNN`、`adspr.jsn`/`adsps.jsn`/
    `adspua.jsn`/`battmgr.jsn`、GPU/ath12k、以及启用 cellular 时的
    `ipa_fws.mdt/.b00..b04`；
  - rootfs（进 `/lib/firmware` 但不一定进 initrd）：BT `qca/brh*`、音频
    topology、modem/modem_pr（若选择打包进 Nix store 而非运行时只读挂载）；
  - 运行时只读 staging：sensor DSP `.so`、persist sensor registry/校准、
    modem EFS 副本；
  - 设备数据：`devices/pagani/` 中的 socinfo、`steinerd/top`、release/target
    常量，由模块安装为 NixOS 路径（例如 `/etc/pagani-sensors/...`），不把
    Phonewave 的 boot-tail erofs 机制带进 NixOS。

## 待实机核对清单

1. 内核：合入 sensors 的 `CONFIG_QCOM_FASTRPC=y` 和 cellular 的 MPSS/IPA/RMNET
   节点并用当前 DTB 启动；核对 `dmesg` 的 remoteproc/IPA/FastRPC probe。
2. 固件：只读检查 `modem_<slot>` 的 `image/` 确含 `adsp.mdt/adsp_dtb.mdt/
   ipa_fws.mdt/modem.mdt/modem_dtb.mdt`，以及 `.bNN` 和 `.jsn`；核对 release
   `Pakala.LA.1.0.r1-01218-STD.PROD-1`；生成并保存 `stock-firmware.sha256`
   到私有/后续提交（不是二进制）。
3. Sensors：核对 `/sys/devices/soc0/{soc_id,revision,hw_platform,...}` 与
   `socinfo/` 覆盖值；`steinerctl raw accel 25` 确认 `steinerd/top=+y`；
   确认 `stock-sensors` 是否还需要额外映射 `dsp_<slot>` 动态库与
   `/dev/ssc_interactive` 显示反馈；验证后启用 `sensors=adsp`。
4. Audio：audio 工作线补齐 topology/UCM 后，启用 `audio-pd=adsp` 并验证
   `OnePlus-Pagani` 声卡；不要在本文件伪造音频可用。
5. Cellular：`dmail/device.toml` 已按主线 IPA 数据写好 data draft；先只读 EFS
   副本验证 `rmtfs`/`tqftpserv` 与 dmail data/SMS 路径，确认后再启用
   `modem=dmail` 并补 `[ims]`；不得写真实分区、停止或解绑 MPSS。
6. Bluetooth：先确认 `brhbtfw20.mbn` 是 ELF 还是 TLV 并提取 stock 固件，之后
   用通用 `radio-addr` 处理地址；不要把 BD address 写进 `device.toml` 或
   nix-config。
7. TEE/PIN/KeyMint、UFS boot LPM、runtime PM：全部实测后再补 `phone.conf`。
