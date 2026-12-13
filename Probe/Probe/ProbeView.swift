//
//  ProbeView.swift
//  HotBox Probe
//

import SwiftUI
import UniformTypeIdentifiers

struct ProbeView: View {
    @StateObject private var model = ProbeModel()

    var body: some View {
        ZStack {
            ProbeTheme.backdrop
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    chainCard
                    rootsCard
                    logCard
                    footer
                }
                .padding(.horizontal, ProbeTheme.gutter)
                .padding(.top, 18)
                .padding(.bottom, 40)
            }
        }
        .onAppear { model.pull() }
    }

    // MARK: header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("HotBox")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(ProbeTheme.ink)
                Text("探针")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(3)
                    .foregroundStyle(ProbeTheme.ember)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(ProbeTheme.ember.opacity(0.13)))
            }
            Text("只验证 hotd0g 链路：XPC → 伪造 bookmark → 沙盒扩展")
                .font(.system(size: 13))
                .foregroundStyle(ProbeTheme.inkDim)
        }
    }

    // MARK: chain

    private var chainCard: some View {
        ProbeCard(pad: 20) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 0) {
                        ProbeLabel(text: "已点亮的根")
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(model.heatLabel)
                                .font(ProbeTheme.display)
                                .monospacedDigit()
                                .foregroundStyle(LinearGradient(colors: [ProbeTheme.emberHot, ProbeTheme.ember],
                                                                startPoint: .top, endPoint: .bottom))
                            Text(model.allHot ? "全通" : "个根")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(ProbeTheme.inkDim)
                        }
                    }
                    Spacer()
                    Circle()
                        .fill(model.connected ? ProbeTheme.ember : ProbeTheme.ash)
                        .frame(width: 8, height: 8)
                        .shadow(color: ProbeTheme.ember.opacity(model.connected ? 0.9 : 0), radius: 6)
                        .padding(.top, 8)
                }

                VStack(spacing: 0) {
                    stage(1, "VoiceShortcuts XPC", model.connected ? "已连接" : "未连接", model.connected)
                    divider
                    stage(2, "伪造 FileProvider bookmark", model.hasCarrier ? "载体就绪" : "无载体", model.hasCarrier)
                    divider
                    stage(3, "sandbox_extension_consume", model.granted > 0 ? "\(model.granted) 个根" : "未授权", model.granted > 0)
                }

                Button {
                    model.run()
                } label: {
                    HStack(spacing: 8) {
                        if model.busy {
                            ProgressView().progressViewStyle(.circular).tint(.black)
                        } else {
                            Image(systemName: "bolt.fill").font(.system(size: 15, weight: .bold))
                        }
                        Text(model.busy ? "跑链路中…" : "跑一次链路")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(ProbeTheme.emberGradient))
                    .shadow(color: ProbeTheme.ember.opacity(model.busy ? 0 : 0.35), radius: 16, y: 8)
                }
                .buttonStyle(PressStyle())
                .disabled(model.busy)

                if let banner = model.banner {
                    Text(banner)
                        .font(.system(size: 12))
                        .foregroundStyle(ProbeTheme.inkDim)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var divider: some View {
        Rectangle().fill(ProbeTheme.hairline).frame(height: 1).padding(.leading, 26)
    }

    private func stage(_ index: Int, _ title: String, _ detail: String, _ ok: Bool) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().strokeBorder(ok ? ProbeTheme.ember : ProbeTheme.ash.opacity(0.5), lineWidth: 1.5)
                    .frame(width: 18, height: 18)
                if ok { Circle().fill(ProbeTheme.ember).frame(width: 8, height: 8) }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(ProbeTheme.ink)
                Text(detail)
                    .font(ProbeTheme.mono)
                    .foregroundStyle(ProbeTheme.inkDim)
            }
            Spacer()
            Text("0\(index)")
                .font(ProbeTheme.mono)
                .foregroundStyle(ProbeTheme.ash)
        }
        .padding(.vertical, 10)
    }

    // MARK: roots

    private var rootsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            ProbeLabel(text: "授权结果")
            ProbeCard(pad: 6) {
                VStack(spacing: 0) {
                    ForEach(model.rows.indices, id: \.self) { i in
                        let row = model.rows[i]
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(row.granted ? ProbeTheme.emberGradient
                                      : LinearGradient(colors: [ProbeTheme.ash.opacity(0.35), ProbeTheme.ash.opacity(0.35)],
                                                       startPoint: .top, endPoint: .bottom))
                                .frame(width: 3, height: 30)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(model.shortName(row.path))
                                    .font(.system(size: 13.5, weight: .medium))
                                    .foregroundStyle(ProbeTheme.ink)
                                Text(row.path.replacingOccurrences(of: "/private/var/mobile", with: "~"))
                                    .font(ProbeTheme.mono)
                                    .foregroundStyle(ProbeTheme.inkDim)
                                    .lineLimit(1).truncationMode(.middle)
                            }
                            Spacer()
                            Text(row.granted ? "✔" : "—")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(row.granted ? ProbeTheme.ember : ProbeTheme.ash)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        if i < model.rows.count - 1 {
                            Rectangle().fill(ProbeTheme.hairline).frame(height: 1).padding(.leading, 16)
                        }
                    }
                }
            }
        }
    }

    // MARK: log

    private var logCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                ProbeLabel(text: "运行日志")
                Spacer()
                Button {
                    UIPasteboard.general.string = model.logText
                    model.banner = "日志已复制"
                    Haptics.tap()
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ProbeTheme.inkDim)
                }
                if #available(iOS 16.0, *) {
                    ShareLink(item: model.logText) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(ProbeTheme.inkDim)
                    }
                }
                Button { model.clearLog() } label: {
                    Text("清空").font(.system(size: 12, weight: .medium)).foregroundStyle(ProbeTheme.inkDim)
                }
            }
            ProbeCard(pad: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    if model.log.isEmpty {
                        Text("还没有跑过。")
                            .font(ProbeTheme.mono).foregroundStyle(ProbeTheme.inkDim)
                    } else {
                        ForEach(model.log.indices, id: \.self) { i in
                            Text(model.log[i])
                                .font(ProbeTheme.mono)
                                .foregroundStyle(ProbeTheme.inkDim)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("hotd0g · lostfnm   /   blobswap · rooootdev")
                .font(ProbeTheme.mono).foregroundStyle(ProbeTheme.inkDim.opacity(0.9))
            Text("AGPL-3.0 · 只在你自己的设备上使用")
                .font(ProbeTheme.mono).foregroundStyle(ProbeTheme.inkDim.opacity(0.6))
        }
        .padding(.top, 4)
    }
}
