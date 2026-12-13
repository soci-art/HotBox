//
//  ProbeModel.swift
//  HotBox Probe
//
//  Runs the hotd0g chain and turns it into one verdict plus three reasons.
//

import Foundation
import Combine
import UIKit
import SwiftUI

struct ProbeStep {
    enum State { case pass, fail, skip, running
        var symbol: String {
            switch self {
            case .pass: return "checkmark.circle.fill"
            case .fail: return "xmark.circle.fill"
            case .skip: return "minus.circle"
            case .running: return "circle.dotted"
            }
        }
        var tint: Color {
            switch self {
            case .pass: return ProbeTheme.pass
            case .fail: return ProbeTheme.ink
            case .skip: return ProbeTheme.ash
            case .running: return ProbeTheme.ash
            }
        }
    }
    let title: String
    let reason: String
    let state: State
}

final class ProbeModel: ObservableObject {
    @Published private(set) var rows: [HBEscapeRootStatus] = []
    @Published private(set) var log: [String] = []
    @Published private(set) var connected = false
    @Published private(set) var hasCarrier = false
    @Published private(set) var carrierPath: String?
    @Published private(set) var lastRun: String?
    @Published private(set) var restoring = false
    @Published private(set) var running = false
    @Published private(set) var finished = false
    @Published var banner: String?

    private var observer: NSObjectProtocol?

    init() {
        pull()
        observer = NotificationCenter.default.addObserver(
            forName: Notification.Name(rawValue: "HBEscapeDidChangeNotification"),
            object: nil, queue: .main
        ) { [weak self] _ in self?.pull() }
    }

    deinit { if let observer { NotificationCenter.default.removeObserver(observer) } }

    var granted: Int { rows.filter(\.granted).count }
    var total: Int { rows.count }

    func shortName(_ path: String) -> String {
        if path == "/private/var/mobile" { return "mobile 根" }
        if path.hasSuffix("Containers/Data/Application") { return "应用容器" }
        if path.hasSuffix("/Media") { return "相册媒体" }
        if path.hasSuffix("/Library") { return "系统资料库" }
        return (path as NSString).lastPathComponent
    }
    /// The two roots that matter for every hotd0g app: the app container tree
    /// and Media. Library is protected on modern builds and is treated as a
    /// bonus, not a requirement.
    /// Containers and Media are what every hotd0g app needs. Library is data
    /// protected on modern builds: the provider refuses to resolve it, so it is
    /// reported but never decides the verdict.
    var essentialRows: [HBEscapeRootStatus] {
        rows.filter {
            $0.path.hasSuffix("Containers/Data/Application") || $0.path.hasSuffix("/Media")
        }
    }
    var essentialGranted: Int { essentialRows.filter(\.granted).count }
    var essentialTotal: Int { max(essentialRows.count, 1) }
    var libraryBlocked: Bool {
        rows.contains { $0.path.hasSuffix("/Library") && !$0.granted }
    }

    var allHot: Bool { finished && !essentialRows.isEmpty && essentialGranted == essentialRows.count }
    var partial: Bool { finished && granted > 0 && !allHot }
    var passed: Bool { allHot }

    var failedRoots: [String] {
        essentialRows.filter { !$0.granted }.map { shortName($0.path) }
    }

    var stateLabel: String {
        if running { return "检测中…" }
        if allHot { return "链路通" }
        if partial { return "部分通" }
        return "链路不通"
    }
    var logText: String { log.joined(separator: "\n") }

    /// Writes the current log to a temp file so it can leave the app through
    /// the share sheet as a real attachment.
    func logFileURL() -> URL? {
        let stamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let name = "HotBox-probe-\(stamp).txt"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        let header = """
        HotBox probe log
        date: \(Date())
        verdict: \(passed ? "pass" : (finished ? "fail" : "not run"))
        roots granted: \(granted)/\(rows.count)
        xpc: \(connected ? "connected" : "down")

        """
        do {
            try (header + logText).write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    var headline: String {
        if running { return "正在连接 VoiceShortcuts、伪造 bookmark、领取沙盒扩展" }
        if restoring {
            if let last = lastRun { return "已记住载体与上次结果（\(last)），正在恢复授权…" }
            return "已记住载体，正在恢复授权…"
        }
        if !finished { return hasCarrier ? "已记住载体，等待检测" : "还没跑过" }
        if allHot {
            let note = libraryBlocked ? "（系统资料库受数据保护，伪造不了，不影响使用）" : ""
            return "本机这套签名下全通：应用容器与相册媒体都能读写，其他 hotd0g App 可用\(note)"
        }
        if partial { return "应用容器或相册媒体没点亮：\(failedRoots.joined(separator: "、"))" }
        return "本机这套签名下，链路断在下面某一步"
    }

    var failureDetail: String? {
        guard finished, granted < rows.count else { return nil }
        return log.suffix(14).joined(separator: "\n")
    }

    var steps: [ProbeStep] {
        let stage1: ProbeStep.State = running ? .running : (connected ? .pass : .fail)
        let stage2: ProbeStep.State = running ? .running : (connected ? (hasCarrier ? .pass : .fail) : .skip)
        let stage3: ProbeStep.State = running ? .running : (granted > 0 ? .pass : (connected ? .fail : .skip))

        return [
            ProbeStep(title: "VoiceShortcuts XPC",
                      reason: connected ? "resume 成功，daemon 接受本次连接"
                                        : "resume 失败：签名档位不对，或 daemon 拒绝该进程",
                      state: stage1),
            ProbeStep(title: "伪造 FileProvider bookmark",
                      reason: !connected ? "上一步没通，未执行"
                             : (hasCarrier ? "自带 bookmark 已就绪，fpid 重写完成" : "bookmark 生成失败"),
                      state: stage2),
            ProbeStep(title: "sandbox_extension_consume",
                      reason: granted > 0 ? "拿到读写的沙盒扩展，共 \(granted) 个根"
                             : (!connected ? "上一步没通，未执行" : "consume 返回 -1：路径越界或被拒"),
                      state: stage3)
        ]
    }

    func pull() {
        rows = HBEscape.shared().rootStatuses
        log = HBEscape.shared().logLines
        connected = HBEscape.shared().isConnected
        hasCarrier = HBEscape.shared().hasCarrier
        carrierPath = HBEscape.shared().carrierPath
        lastRun = Self.loadLastRun()
    }

    // MARK: remembered state

    private static let lastRunKey = "HBLastRunSummary"

    private static func loadLastRun() -> String? {
        guard let raw = UserDefaults.standard.dictionary(forKey: lastRunKey),
              let date = raw["date"] as? Date,
              let granted = raw["granted"] as? Int,
              let total = raw["total"] as? Int else { return nil }
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm"
        let verdict = granted == total ? "全通" : (granted > 0 ? "部分通" : "不通")
        return "\(f.string(from: date)) · \(verdict) \(granted)/\(total)"
    }

    private func saveLastRun() {
        UserDefaults.standard.set(["date": Date(), "granted": granted, "total": rows.count],
                                  forKey: Self.lastRunKey)
        lastRun = Self.loadLastRun()
    }

    func adopt(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let bookmark = try url.bookmarkData(options: [],
                                                includingResourceValuesForKeys: nil,
                                                relativeTo: nil)
            var error: NSString?
            let ok = HBEscape.shared().storeCarrierBookmark(bookmark, error: &error)
            pull()
            if ok {
                Haptics.ok()
                run()
            } else {
                Haptics.warn()
                banner = (error as String?) ?? "这个文件夹没有 FileProvider id"
            }
        } catch {
            Haptics.warn()
            banner = error.localizedDescription
        }
    }

    func clearMemory() {
        HBEscape.shared().forgetAll()
        UserDefaults.standard.removeObject(forKey: Self.lastRunKey)
        finished = false
        running = false
        banner = "已清除记住的载体、上次结果和日志"
        lastRun = nil
        pull()
        Haptics.warn()
    }

    /// Re-grants silently after a relaunch: the sandbox extension never
    /// survives process death, but the carrier and the verdict do.
    func restoreIfPossible() {
        guard hasCarrier, !running, !finished else { return }
        restoring = true
        run()
    }

    func run() {
        guard !running else { return }
        guard hasCarrier else {
            finished = true
            banner = "先点「选择载体」，挑一个「我的 iPhone」下的文件夹"
            Haptics.warn()
            return
        }
        running = true
        finished = false
        banner = nil
        Haptics.tap()
        Task.detached(priority: .userInitiated) {
            _ = HBEscape.shared().grantAllRoots()
            await MainActor.run {
                self.pull()
                self.running = false
                self.restoring = false
                self.finished = true
                self.saveLastRun()
                if self.granted > 0 { Haptics.ok() } else { Haptics.warn() }
            }
        }
    }
}
