# HotBox

**[English](#) · [简体中文](README.zh-CN.md)**

A probe for the hotd0g chain on iOS. It does not host apps — it does one thing: prove that **siri XPC → forged FileProvider bookmark → sandbox extension** still works on your build and your signing, and show exactly which step breaks when it doesn't.

Built on [hotd0g](https://github.com/lostfnm/hotd0g) by lostfnm.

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

## What we verified

Tested on a real device, signed with a certificate whose provisioning profile is bound to one explicit App ID. Two things came out of it, and both are simple:

**1. How to sign this probe.** Open the project's bundle identifier and change it to the App ID written in your provisioning profile (the same string that shows up as `application-identifier` minus the team prefix). Sign with that certificate and that profile. That is the whole preparation — no helper app, no token to paste. If your profile is a wildcard one (SideStore, AltStore, Sideloadly, ESign all use those), skip this: `com.sociart.hotbox` signs and installs unchanged.

**2. What the green result buys you.** Once the chain goes through here — the screen says 链路通 — every other app that relies on hotd0g runs normally on the same setup. You do not have to change each app's Bundle ID, and you do not have to re-sign them one by one: the sandbox extension is granted to the process, and the apps you launch afterwards inherit it. The probe is not a separate feature, it is the proof that the rest will work.

Two side notes from testing:

- A carrier folder is required and it has to be FileProvider-backed. The app's own sandbox root produces a bookmark with no `fpid` record, so forging cannot start from it; that shows up as `载体里没有 fpid 记录` with `0/3` roots.
- The `siri` entitlement is not needed. What does matter is that the XPC connection survives `resume` — if the log says `XPC 连接被中断` right away, the signing tier is wrong and nothing after step 1 will run.

## Using it

1. Set the bundle id to your profile's App ID (wildcard profiles: skip), sign, install.
2. Tap **选择载体文件夹** and pick any folder under **On My iPhone**. Only its bookmark bytes are read.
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

AGPL-3.0. The chain itself comes from hotd0g; see that project for its own terms.
