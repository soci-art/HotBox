# HotBox

**[English](#) · [简体中文](README.zh-CN.md)**

A probe for the hotd0g chain on iOS. It does not host apps — it does one thing: prove that **siri XPC → forged FileProvider bookmark → sandbox extension** still works on your build and your signing, and show exactly which step breaks when it doesn't.

Built on the work of [lostfnm](https://github.com/lostfnm/hotd0g) (the escape) and [rooootdev](https://github.com/rooootdev/blobswap) (bookmark forging and the carrier-folder trick).

## The chain

```
com.apple.siri.VoiceShortcuts.xpc
  └─ resolveBookmarkData( forged bookmark )
        fpid: fp:/<blob>/com.apple.mobileslideshow.PhotosFileProvider//../../../../../<dir>
        <blob> is a genuine HMAC borrowed from a carrier folder
  └─ FPSandboxingURLWrapper.scope
  └─ sandbox_extension_consume(scope)     handle ≥ 0 → that directory is open
  └─ sandbox_extension_issue_file("com.apple.app-sandbox.read-write", path, 0) → token
```

The probe runs the same grant the container does, with the same coverage: the three seed roots first (`Containers/Data/Application`, `Media`, `Library`), then **every directory under `/private/var/mobile` that the opened scope lets it enumerate**. Permissions are not reduced for the probe.

## Findings

Verified on device, signed with a certificate whose profile is bound to one explicit App ID:

- **Only one app has to carry that App ID.** Point a single app's `PRODUCT_BUNDLE_IDENTIFIER` at the profile's App ID once; everything else signed with the same certificate keeps its own default bundle id and still installs and runs normally.
- Wildcard profiles (SideStore / AltStore / Sideloadly / ESign) need no bundle-id change at all — `com.sociart.hotbox` signs and runs as-is.
- No carrier folder is needed. The probe bookmarks its own sandbox root and forges from it, so the whole chain runs from a single tap.
- What does matter: the XPC connection must survive `resume`. If the log shows `XPC 连接被中断` immediately, the signing tier is wrong, and nothing after step 1 will run.

## Using it

1. Sign and install the probe.
2. Tap **跑一次链路**. No folder to pick: the probe bookmarks its own sandbox root and forges from that.
3. Three stages light up; the log ends with `授权完成：N/N 个根`.
4. Copy or share the log when you report a result.

### What it proves, and what it doesn't

- Proves: the daemon resolves a forged bookmark for this process, and the returned scope grants read/write on the enumerated roots.
- Does not prove: that a *different* process can consume the same token — the probe issues tokens but keeps its scope to itself.
- Encrypted App Store binaries are irrelevant here; the probe runs no guest code.

## Build

```bash
python3 Tools/make_icons.py     # light / dark / tinted icons
open Probe/HotBoxProbe.xcodeproj
```

CI (`.github/workflows/build.yml`) is manual only: Actions → Xcode - Build → Run workflow, artifact `HotBox.ipa`.

## License

AGPL-3.0. Contains code derived from blobswap (GPL-3.0), combined here under AGPL-3.0.
