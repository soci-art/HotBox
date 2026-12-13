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
            ProbeTheme.backdrop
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
        .task { if model.hasCarrier { model.run() } }
        .fileImporter(isPresented: $picking,
                      allowedContentTypes: [.folder],
                      allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let url = urls.first { model.adopt(url) }
        }
    }

    // MARK: verdict

    private var verdict: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("HotBox")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(ProbeTheme.ink)
                Text("探针")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(3)
                    .foregroundStyle(ProbeTheme.ember)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(ProbeTheme.ember.opacity(0.13)))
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

            ProbeCard(pad: 22) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(model.running ? ProbeTheme.ash.opacity(0.25)
                                      : (model.passed ? ProbeTheme.ember.opacity(0.18) : ProbeTheme.raised))
                                .frame(width: 46, height: 46)
                            if model.running {
                                ProgressView().tint(ProbeTheme.ember)
                            } else {
                                Image(systemName: model.passed ? "bolt.fill" : "bolt.slash.fill")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(model.passed ? ProbeTheme.ember : ProbeTheme.inkDim)
                            }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(model.running ? "检测中…" : (model.passed ? "链路通" : "链路不通"))
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(model.running ? ProbeTheme.inkDim
                                                 : (model.passed ? ProbeTheme.ember : ProbeTheme.ink))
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
                    }
                    .buttonStyle(PressStyle())

                    Button { model.run() } label: {
                        Text(model.running ? "跑链路中…" : "重新检测")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(model.running ? ProbeTheme.inkDim : .black)
                            .frame(maxWidth: .infinity).frame(height: 46)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(model.running ? AnyShapeStyle(ProbeTheme.raised) : AnyShapeStyle(ProbeTheme.emberGradient)))
                    }
                    .buttonStyle(PressStyle())
                    .disabled(model.running)
                }
            }
        }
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
