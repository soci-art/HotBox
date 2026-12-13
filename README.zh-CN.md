# HotBox 热盒

**[English](README.md) · 简体中文**

一个 hotd0g 链路的探针。它不装 App，只做一件事：证明 **siri XPC → 伪造 FileProvider bookmark → 沙盒扩展** 在你这个系统版本、这套签名下还通，并在不通时指出断在哪一步。

基于 [lostfnm](https://github.com/lostfnm/hotd0g)（漏洞本体）与 [rooootdev](https://github.com/rooootdev/blobswap)（bookmark 伪造与载体文件夹方案）。

## 链路

```
com.apple.siri.VoiceShortcuts.xpc
  └─ resolveBookmarkData( 伪造的 bookmark )
        fpid: fp:/<blob>/com.apple.mobileslideshow.PhotosFileProvider//../../../../../<目录>
        <blob> 是从载体文件夹借来的真实 HMAC
  └─ FPSandboxingURLWrapper.scope
  └─ sandbox_extension_consume(scope)     handle ≥ 0 → 该目录打开
  └─ sandbox_extension_issue_file("com.apple.app-sandbox.read-write", path, 0) → 令牌
```

探针跑的是和容器完全相同的授权：先点亮三个种子根（`Containers/Data/Application`、`Media`、`Library`），再枚举并点亮 **`/private/var/mobile` 下所有能列出来的目录**。探针不缩减权限。

## 已验证的发现

在真机上、用绑定单一精确 App ID 的证书签名验证：

- **只需要一个 App 挂这个 App ID。** 把某一个 App 的 `PRODUCT_BUNDLE_IDENTIFIER` 指向 profile 的 App ID 一次即可；同一张证书签的其他 App 保持自己的默认 Bundle ID，照样安装、照样运行。
- 通配 profile（SideStore / AltStore / Sideloadly / ESign）根本不用改 Bundle ID，`com.sociart.hotbox` 原样签装即可。
- 链路不需要 `siri` entitlement；探针会显示它，但不依赖它。
- 真正要命的是 XPC 连接要活过 `resume`。日志里一上来就 `XPC 连接被中断`，说明签名档位不对，第一步之后什么都不会发生。

## 使用

1. 签名安装探针。
2. 点 **选择文件夹** → 选「我的 iPhone」下任意文件夹当载体。只读它的 bookmark 字节。
3. 点 **跑一次链路**。三段指示依次点亮，日志以 `授权完成：N/N 个根` 结尾。
4. 报告问题时把日志复制或分享出来。

### 它能证明什么，不能证明什么

- 能证明：该 daemon 会为当前进程解析伪造 bookmark，返回的 scope 让枚举到的根可读可写。
- 不能证明：另一个进程能消费同一份令牌——探针能签发令牌，但 scope 只留在自己进程里。
- App Store 加密包与此无关，探针不运行任何 guest 代码。

## 构建

```bash
python3 Tools/make_icons.py     # 浅色 / 深色 / tinted 图标
open Probe/HotBoxProbe.xcodeproj
```

CI（`.github/workflows/build.yml`）只手动触发：Actions → Xcode - Build → Run workflow，产物 `HotBox.ipa`。

## 许可

AGPL-3.0。包含源自 blobswap（GPL-3.0）的代码，在此以 AGPL-3.0 合并。
