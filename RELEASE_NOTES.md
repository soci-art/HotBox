# HotBox 0.0.2

**[English](#english) · [简体中文](#chinese)**

## English

First probe build.

- Runs the hotd0g chain on demand and reports it as three stages: XPC connection, forged bookmark, `sandbox_extension_consume`.
- Carrier folder is back and required: pick any folder under **On My iPhone** (FileProvider-backed). The sandbox root has no `fpid`, which is why the self-bookmark attempt failed.
- Grants the same coverage the container uses: the three seed roots, then every directory under `/private/var/mobile` that becomes listable.
- Shows per-root results, a live log with copy and share, and the issued sandbox token (masked) for reference.
- Light and dark appearance, with light, dark and tinted app icons.

## 简体中文

首个探针版本。

- 按需跑 hotd0g 链路，拆成三段展示：XPC 连接、伪造 bookmark、`sandbox_extension_consume`。
- 载体文件夹回来了，且必须有：选「我的 iPhone」下任意文件夹（FileProvider 支持）。沙盒根没有 `fpid`，自带 bookmark 那条路走不通。
- 授权范围与容器一致：先三个种子根，再点亮 `/private/var/mobile` 下所有能枚举到的目录。
- 显示每个根的结果、可复制/分享的实时日志，以及签发出来的沙盒令牌（打码显示）。
- 支持浅色与深色外观，图标含浅色、深色、tinted 三套。
