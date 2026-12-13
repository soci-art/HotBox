# HotBox 0.0.1

**[English](#english) · [简体中文](#chinese)**

## English

First probe build.

- Runs the hotd0g chain on demand and reports it as three stages: XPC connection, forged bookmark, `sandbox_extension_consume`.
- No carrier folder to pick: the probe bookmarks its own sandbox root and forges from it.
- Grants the same coverage the container uses: the three seed roots, then every directory under `/private/var/mobile` that becomes listable.
- Shows per-root results, a live log with copy and share, and the issued sandbox token (masked) for reference.
- Light and dark appearance, with light, dark and tinted app icons.

## 简体中文

首个探针版本。

- 按需跑 hotd0g 链路，拆成三段展示：XPC 连接、伪造 bookmark、`sandbox_extension_consume`。
- 不用选载体文件夹：探针给自己的沙盒根做 bookmark 再伪造。
- 授权范围与容器一致：先三个种子根，再点亮 `/private/var/mobile` 下所有能枚举到的目录。
- 显示每个根的结果、可复制/分享的实时日志，以及签发出来的沙盒令牌（打码显示）。
- 支持浅色与深色外观，图标含浅色、深色、tinted 三套。
