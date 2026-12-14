# HotBox release notes

## 0.0.2

### English

- `Containers` and `Media` now try the `PhotosFileProvider` traversal first (the proven path); `LocalStorage fid=<inode>` is the fallback. `Library` keeps `fid` only.
- `Couldn't communicate with a helper application` is treated as transient, not a refusal: the whole candidate set is retried three times, 0.5 s and 1.0 s apart, and the success line notes which round got through. Only after three dead rounds does a root report `helper 没应答（瞬时）`.
- The partial banner now says `没通` instead of `被拒`.
- Removed the leftover debugging copy of `HBEscape.m`.

### 简体中文

- `Containers`、`Media` 先走 `PhotosFileProvider` 遍历（已验证的路径），`LocalStorage fid=<inode>` 降为后备；`Library` 仍只有 `fid` 一条路。
- `Couldn't communicate with a helper application` 按瞬时失败处理，不再当成被拒：整组候选重试三轮，间隔 0.5s、1.0s，成功后日志标出第几轮通过；三轮都撞不上才写 `helper 没应答（瞬时）`。
- 部分通的横幅从「被拒」改成「没通」。
- 删掉遗留的 `HBEscape.m` 调试副本。

## 0.0.1

### English

First probe build.

- Runs the hotd0g chain on demand and reports it as three stages: XPC connection, forged bookmark, `sandbox_extension_consume`.
- Carrier folder is required: pick any folder under **On My iPhone** (FileProvider-backed). The sandbox root has no `fpid`, so a self-bookmark cannot start the forge.
- Covers all three roots hotd0g reaches: `/private/var/mobile/Containers` and `Media` through `PhotosFileProvider` traversal, `/private/var/mobile/Library` through `LocalStorage` with `fid=<inode>`. All three must light up.
- The carrier and the last verdict are remembered; reopening the app re-grants silently. **Clear memory** resets it.
- Shows per-root results, a live log with copy and share, and the issued sandbox token (masked) for reference.
- Light and dark appearance, with light, dark and tinted app icons.

### 简体中文

首个探针版本。

- 按需跑 hotd0g 链路，拆成三段展示：XPC 连接、伪造 bookmark、`sandbox_extension_consume`。
- 载体文件夹必须有：选「我的 iPhone」下任意文件夹（FileProvider 支持）。沙盒根没有 `fpid`，自带 bookmark 起不了头。
- 覆盖 hotd0g 能到达的全部三个根：`Containers` 与 `Media` 走 `PhotosFileProvider` 遍历，`Library` 走 `LocalStorage` 的 `fid=<inode>`。三个都亮才算通。
- 载体与上次结果都会记住，重开 App 自动恢复授权；「清除记忆」可重置。
- 显示每个根的结果、可复制/分享的实时日志，以及签发出来的沙盒令牌（打码显示）。
- 支持浅色与深色外观，图标含浅色、深色、tinted 三套。
