# HotBox 热盒

**[English](README.md) · 简体中文**

一个 hotd0g 链路的探针。它不装 App，只做一件事：证明 **siri XPC → 伪造 FileProvider bookmark → 沙盒扩展** 在你这个系统版本、这套签名下还通，并在不通时指出断在哪一步。

基于 lostfnm 的 [hotd0g](https://github.com/lostfnm/hotd0g)。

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

在真机上、用绑定单一精确 App ID 的证书签名验证过。结论只有两条，都很直白：

**1. 这个探针怎么签。** 把工程的 Bundle ID 改成你描述文件里那个 App ID（就是 `application-identifier` 去掉团队前缀的那串），然后用这张证书和这份描述文件签名。准备工作就这一件事，没有辅助 App，也不用粘贴令牌。如果你的描述文件是通配的（SideStore、AltStore、Sideloadly、ESign 用的都是通配），这一步直接跳过，`com.sociart.hotbox` 原样签装。

**2. 跑通之后能换来什么。** 只要这里显示「链路通」，同一套环境下其他用 hotd0g 的 App 就能正常使用。你不需要逐个去改它们的 Bundle ID，也不需要一个个重签：沙盒扩展是发给进程的，之后启动的 App 直接继承。探针不是一个额外功能，它是「其余都能跑」的证明。

测试里另外两条经验：

- 载体文件夹必须有，而且得是 FileProvider 支持的目录。App 自己的沙盒根生成的 bookmark 里没有 `fpid` 记录，伪造没法从它开始——症状就是日志里的 `载体里没有 fpid 记录` 和 `0/3`。
- 不需要 `siri` entitlement。真正要命的是 XPC 连接要活过 `resume`：日志一上来就 `XPC 连接被中断`，说明签名档位不对，第一步之后什么都不会发生。

## 使用

1. 把 Bundle ID 改成描述文件里的 App ID（通配 profile 跳过），签名安装。
2. 点 **选择载体文件夹**，选「我的 iPhone」下任意文件夹。只读它的 bookmark 字节。
3. 三段指示依次点亮，日志以 `授权完成：N/N 个根` 结尾。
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

AGPL-3.0。链路本身来自 hotd0g，其条款见上游项目。
