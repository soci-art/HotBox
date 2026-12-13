# HotBox 0.0.1

**[English](#english) · [简体中文](#chinese)**

## English

First probe build.

- Runs the hotd0g chain on demand and reports it as three stages: XPC connection, forged bookmark, `sandbox_extension_consume`.
- Carrier folder is required: pick any folder under **On My iPhone** (FileProvider-backed). The sandbox root has no `fpid`, so a self-bookmark cannot start the forge.
- Covers all three roots hotd0g reaches: `/private/var/mobile/Containers` and `Media` through `PhotosFileProvider` traversal, `/private/var/mobile/Library` through `LocalStorage` with `fid=<inode>`. All three must light up.
- The carrier and the last verdict are remembered; reopening the app re-grants silently. **Clear memory** resets it.
- Shows per-root results, a live log with copy and share, and the issued sandbox token (masked) for reference.
- Light and dark appearance, with light, dark and tinted app icons.

## 简体中文

首个探针版本。

- 按需跑 hotd0g 链路，拆成三段展示：XPC 连接、伪造 bookmark、`sandbox_extension_consume`。
- 载体文件夹必须有：选「我的 iPhone」下任意文件夹（FileProvider 支持）。沙盒根没有 `fpid`，自带 bookmark 起不了头。
- 覆盖 hotd0g 能到达的全部三个根：`Containers` 与 `Media` 走 `PhotosFileProvider` 遍历，`Library` 走 `LocalStorage` 的 `fid=<inode>`。三个都亮才算通。
- 载体与上次结果都会记住，重开 App 自动恢复授权；「清除记忆」可重置。
- 显示每个根的结果、可复制/分享的实时日志，以及签发出来的沙盒令牌（打码显示）。
- 支持浅色与深色外观，图标含浅色、深色、tinted 三套。
