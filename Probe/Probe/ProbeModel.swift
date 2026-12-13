//
//  ProbeModel.swift
//  HotBox Probe
//
//  Swift face of HBEscape: mirrors state, keeps XPC work off the main thread.
//

import Foundation
import Combine
import UIKit

final class ProbeModel: ObservableObject {
    @Published private(set) var rows: [HBEscapeRootStatus] = []
    @Published private(set) var log: [String] = []
    @Published private(set) var connected = false
    @Published private(set) var hasCarrier = false
    @Published private(set) var carrierPath: String?
    @Published private(set) var token: String?
    @Published private(set) var busy = false
    @Published var banner: String?

    private var observer: NSObjectProtocol?

    init() {
        pull()
        observer = NotificationCenter.default.addObserver(
            forName: Notification.Name(rawValue: "HBEscapeDidChangeNotification"),
            object: nil, queue: .main
        ) { [weak self] _ in self?.pull() }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    var granted: Int { rows.filter(\.granted).count }
    var total: Int { rows.count }
    var allHot: Bool { !rows.isEmpty && granted == rows.count }
    var heatLabel: String { "\(granted)/\(total)" }
    var logText: String { log.joined(separator: "\n") }

    var maskedToken: String? {
        guard let token else { return nil }
        let parts = token.components(separatedBy: ";")
        guard parts.count >= 2, let last = parts.last else { return "••••" }
        return "\(parts[0]);••••;\(last)"
    }

    func shortName(_ path: String) -> String {
        if path.hasSuffix("Containers/Data/Application") { return "App 容器" }
        if path.hasSuffix("/Media") { return "相册媒体" }
        if path.hasSuffix("/Library") { return "系统资料库" }
        return (path as NSString).lastPathComponent
    }

    func pull() {
        rows = HBEscape.shared().rootStatuses
        log = HBEscape.shared().logLines
        connected = HBEscape.shared().isConnected
        hasCarrier = HBEscape.shared().hasCarrier
        carrierPath = HBEscape.shared().carrierPath
    }

    func run() {
        guard !busy else { return }
        busy = true
        banner = nil
        Haptics.tap()
        Task.detached(priority: .userInitiated) {
            let n = HBEscape.shared().grantAllRoots()
            await MainActor.run {
                self.busy = false
                self.pull()
                if n > 0 { Haptics.ok() } else {
                    Haptics.warn()
                    self.banner = self.hasCarrier
                        ? "链路没通：看日志里 XPC / resolve / consume 哪一步断了。"
                        : "先选一个「我的 iPhone」里的文件夹当载体。"
                }
            }
        }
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
                banner = "载体：\(url.lastPathComponent)"
                run()
            } else {
                Haptics.warn()
                banner = (error as String?) ?? "这个文件夹不能当载体"
            }
        } catch {
            Haptics.warn()
            banner = error.localizedDescription
        }
    }

    func clearCarrier() {
        HBEscape.shared().clearCarrier()
        pull()
        Haptics.tap()
    }

    func makeToken() {
        guard let first = rows.first(where: { $0.granted })?.path else {
            banner = "先让至少一个根点亮，再签发令牌。"
            Haptics.warn()
            return
        }
        Task.detached(priority: .userInitiated) {
            let value = HBEscape.shared().issueToken(forPath: first)
            await MainActor.run {
                self.token = value
                if let value {
                    UIPasteboard.general.string = value
                    self.banner = "令牌已复制（\(value.count) 字节）"
                    Haptics.ok()
                } else {
                    self.banner = "签发失败"
                    Haptics.warn()
                }
            }
        }
    }

    func clearLog() {
        HBEscape.shared().clearLog()
        pull()
    }
}
