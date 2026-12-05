# op-CI

基于 GitHub Actions 的 ImmortalWrt / LibWrt 固件云编译项目。默认源码为 [LiBwrt/LibWrt](https://github.com/LiBwrt/LibWrt)（`25.12-nss` 分支，高通 NSS 硬件加速），编译产物发布到本仓库 Releases。

## 支持机型

| 机型 | 源码设备名 | 平台 | WiFi 变体 |
|---|---|---|---|
| 京东云亚瑟（AX1800 Pro） | `jdcloud_re-ss-01` | IPQ60XX | 有 / 无 |
| 太乙（RE-CS-07） | `jdcloud_re-cs-07` | IPQ60XX | 仅无（硬件无无线） |
| Linksys HomeWRK | `linksys_homewrk` | IPQ807X | 有 / 无 |

## 固件默认设置

- 管理地址：`192.168.12.1`
- WiFi 密码：空（开放网络，有 WiFi 变体适用）
- 有 WiFi 版本的 SSID：`品牌英文-` + 5 位随机字母，每次编译重新生成（Linksys → `Linksys-XXXXX`，京东云亚瑟 → `JDCloud-XXXXX`）
- 默认主题：vantage
- 语言：简体中文

## 编译方式

- **定时**：每 20 天自动编译一次（每天触发检查，仅编译日放行）
- **手动**：Actions 页面 → `op-CI Build` → Run workflow，可指定设备、WiFi 变体、临时插件、仅校验配置

手动触发不受编译日限制；`dry_run` 勾选后只生成配置不编译。

## 目录说明

```
.github/workflows/build.yml       入口：定时门控 + 设备矩阵
.github/workflows/compile.yml     编译核心（下载、编译、打包、发布）
.github/workflows/housekeeping.yml 清理旧运行记录与缓存
profiles/                         机型 profile 与通用插件配置
scripts/                          包同步、默认设置脚本
```

## 自定义

- 改插件 / 内核模块：`profiles/common.txt`
- 改机型开关：`profiles/*.txt`
- 改默认 IP / 主机名 / WiFi：`build.yml` 的 `with.ip`、矩阵 `name`，以及 `scripts/apply-defaults.sh`
- 临时调插件：手动运行时填 `packages` 参数（每行一个 `CONFIG_PACKAGE_xxx=y/n`）

## 说明

- Release 按 tag 存在性检查，同名 tag 跳过，不覆盖历史发行。
- 管理页面与固件按「现状」提供，刷机前请备份原厂固件及 ART/eeprom 分区。
- 本项目基于上游源码二次开发，代码按 MIT 协议开源（见 `LICENSE`）。
