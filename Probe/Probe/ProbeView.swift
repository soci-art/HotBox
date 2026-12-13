//
//  ProbeView.swift
//  HotBox Probe
//
//  One screen. Does the chain work, and if not, where did it stop.
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ProbeView: View {
    @StateObject private var model = ProbeModel()
    @State private var picking = false

    var body: some View {
        ZStack {
            if model.passed {
                ZStack {
                    ProbeTheme.page
                    RadialGradient(colors: [ProbeTheme.pass.opacity(0.30), ProbeTheme.pass.opacity(0)],
                                   center: .top, startRadius: 8, endRadius: 620)
                }
                .ignoresSafeArea()
                .transition(.opacity)
            } else {
                ProbeTheme.backdrop
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    verdict
                    steps
                    if let detail = model.failureDetail {
                        reasonCard(detail)
                    }
                    footer
                }
                .padding(.horizontal, ProbeTheme.gutter)
                .padding(.top, 24)
                .padding(.bottom, 36)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.72), value: model.passed)
        .task { model.restoreIfPossible() }
        .fileImporter(isPresented: $picking,
                      allowedContentTypes: [.folder],
                      allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let url = urls.first { model.adopt(url) }
        }
    }

    private var verdictColor: Color {
        if model.passed { return ProbeTheme.pass }
        if model.partial { return ProbeTheme.ember }
        return ProbeTheme.ink
    }

    // MARK: verdict

    private var verdict: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("HotBox")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(ProbeTheme.ink)
                Spacer()
                Button {
                    UIPasteboard.general.string = model.logText
                    Haptics.tap()
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ProbeTheme.inkDim)
                        .frame(width: 32, height: 32)
                }
                if #available(iOS 16.0, *) {
                    if let url = model.logFileURL() {
                        ShareLink(item: url) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(ProbeTheme.inkDim)
                                .frame(width: 32, height: 32)
                        }
                    }
                }
            }

            if model.passed || model.partial {
                HStack(spacing: 10) {
                    Image(systemName: model.passed ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 18, weight: .bold))
                    Text(model.passed
                         ? "链路通 · 全部 \(model.granted) 个根已授权，其他 hotd0g App 可用"
                         : "部分通 · 只点亮 \(model.granted)/\(model.total) 个根：\(model.failedRoots.joined(separator: "、")) 被拒")
                        .font(.system(size: 13.5, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.black)
                .padding(.horizontal, 16).padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(model.passed ? AnyShapeStyle(ProbeTheme.passGradient) : AnyShapeStyle(ProbeTheme.emberGradient)))
                .shadow(color: (model.passed ? ProbeTheme.pass : ProbeTheme.ember).opacity(0.45), radius: 18, y: 8)
                .transition(.scale(scale: 0.96).combined(with: .opacity))
            }

            ProbeCard(pad: 22) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(model.running ? ProbeTheme.ash.opacity(0.25)
                                      : (model.passed ? ProbeTheme.pass.opacity(0.22)
                                         : (model.partial ? ProbeTheme.ember.opacity(0.18) : ProbeTheme.raised)))
                                .frame(width: model.passed ? 62 : 46, height: model.passed ? 62 : 46)
                                .overlay(Circle().strokeBorder(verdictColor.opacity(model.passed || model.partial ? 0.5 : 0), lineWidth: 2))
                            if model.running {
                                ProgressView().tint(ProbeTheme.ember)
                            } else {
                                Image(systemName: model.passed ? "checkmark"
                                      : (model.partial ? "exclamationmark" : "bolt.slash.fill"))
                                    .font(.system(size: model.passed ? 28 : 22, weight: .heavy))
                                    .foregroundStyle(model.running ? ProbeTheme.inkDim : verdictColor)
                            }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(model.stateLabel)
                                .font(.system(size: model.passed ? 38 : 30, weight: .heavy, design: .rounded))
                                .foregroundStyle(model.running ? ProbeTheme.inkDim : verdictColor)
                                .shadow(color: verdictColor.opacity(model.passed ? 0.45 : 0), radius: 12)
                            Text(model.headline)
                                .font(.system(size: 12.5))
                                .foregroundStyle(ProbeTheme.inkDim)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }

                    Button {
                        Haptics.tap()
                        picking = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: model.hasCarrier ? "folder.fill.badge.checkmark" : "folder.badge.plus")
                                .font(.system(size: 13, weight: .semibold))
                            Text(model.hasCarrier ? "换一个载体文件夹" : "选择载体文件夹")
                                .font(.system(size: 13.5, weight: .semibold))
                        }
                        .foregroundStyle(ProbeTheme.ember)
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(ProbeTheme.ember.opacity(0.38), lineWidth: 1))
                        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(PressStyle())

                    HStack(spacing: 6) {
                        Image(systemName: model.hasCarrier ? "checkmark.circle.fill" : "circle.dashed")
                            .font(.system(size: 11))
                            .foregroundStyle(model.hasCarrier ? ProbeTheme.pass : ProbeTheme.ash)
                        Text(model.hasCarrier
                             ? "载体已记住：\(shortPath(model.carrierPath))"
                             : "还没选过载体，选一次以后会记住")
                            .font(ProbeTheme.mono)
                            .foregroundStyle(ProbeTheme.inkDim)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer(minLength: 0)
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 11))
                            .foregroundStyle(ProbeTheme.ash)
                        Text(model.lastRun.map { "上次检测：\($0)" } ?? "还没检测过")
                            .font(ProbeTheme.mono)
                            .foregroundStyle(ProbeTheme.inkDim)
                        Spacer(minLength: 8)
                        Button {
                            model.clearMemory()
                        } label: {
                            Text("清除记忆")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(ProbeTheme.ember)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Capsule().fill(ProbeTheme.ember.opacity(0.12)))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(PressStyle())
                    }

                    Button { model.run() } label: {
                        Text(model.running ? "跑链路中…" : "重新检测")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(model.running ? ProbeTheme.inkDim : .black)
                            .frame(maxWidth: .infinity).frame(height: 46)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(model.running ? AnyShapeStyle(ProbeTheme.raised) : AnyShapeStyle(ProbeTheme.emberGradient)))
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(PressStyle())
                    .disabled(model.running)
                }
            }
        }
    }

    private func shortPath(_ path: String?) -> String {
        guard let path else { return "?" }
        let squeezed = path
            .replacingOccurrences(of: "/private/var/mobile/Containers/Shared/AppGroup/", with: "AppGroup/")
            .replacingOccurrences(of: "/private/var/mobile", with: "~")
        if squeezed.count <= 46 { return squeezed }
        return "…" + squeezed.suffix(44)
    }

    // MARK: steps

    private var steps: some View {
        VStack(alignment: .leading, spacing: 10) {
            ProbeLabel(text: "链路")
            ProbeCard(pad: 4) {
                VStack(spacing: 0) {
                    ForEach(model.steps.indices, id: \.self) { i in
                        let step = model.steps[i]
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: step.state.symbol)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(step.state.tint)
                                .frame(width: 20)
                                .padding(.top, 1)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step.title)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(ProbeTheme.ink)
                                Text(step.reason)
                                    .font(.system(size: 12))
                                    .foregroundStyle(ProbeTheme.inkDim)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 13)
                        if i < model.steps.count - 1 {
                            Rectangle().fill(ProbeTheme.hairline).frame(height: 1).padding(.leading, 48)
                        }
                    }
                }
            }
        }
    }

    private func reasonCard(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ProbeLabel(text: "原因")
            ProbeCard(pad: 14) {
                Text(text)
                    .font(ProbeTheme.mono)
                    .foregroundStyle(ProbeTheme.inkDim)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
        }
    }

    private var footer: some View {
        Text("hotd0g · lostfnm   /   AGPL-3.0")
            .font(ProbeTheme.mono)
            .foregroundStyle(ProbeTheme.inkDim.opacity(0.6))
            .padding(.top, 2)
    }
}
