//
//  ProbeTheme.swift
//  HotBox Probe
//
//  A kiln instrument panel: charcoal chamber, ember readouts, one accent used
//  hard. Light mode is warm paper with burnt terracotta. No glass on content.
//

import SwiftUI
import UIKit

enum ProbeTheme {
    static let ember = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 1.00, green: 0.44, blue: 0.20, alpha: 1)
            : UIColor(red: 0.72, green: 0.22, blue: 0.05, alpha: 1)
    })
    static let emberHot = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 1.00, green: 0.72, blue: 0.38, alpha: 1)
            : UIColor(red: 0.94, green: 0.52, blue: 0.18, alpha: 1)
    })
    static let page = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.043, green: 0.039, blue: 0.035, alpha: 1)
            : UIColor(red: 0.980, green: 0.965, blue: 0.945, alpha: 1)
    })
    static let card = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.096, green: 0.088, blue: 0.080, alpha: 1)
            : UIColor.white
    })
    static let raised = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.140, green: 0.128, blue: 0.116, alpha: 1)
            : UIColor(red: 0.955, green: 0.937, blue: 0.912, alpha: 1)
    })
    static let hairline = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.10)
            : UIColor(white: 0, alpha: 0.10)
    })
    static let ink = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.973, green: 0.953, blue: 0.925, alpha: 1)
            : UIColor(red: 0.10, green: 0.086, blue: 0.071, alpha: 1)
    })
    static let inkDim = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.66, green: 0.63, blue: 0.59, alpha: 1)
            : UIColor(red: 0.41, green: 0.376, blue: 0.337, alpha: 1)
    })
    static let pass = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.30, green: 0.92, blue: 0.56, alpha: 1)
            : UIColor(red: 0.04, green: 0.60, blue: 0.32, alpha: 1)
    })
    static let passDeep = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.10, green: 0.55, blue: 0.32, alpha: 1)
            : UIColor(red: 0.02, green: 0.42, blue: 0.22, alpha: 1)
    })

    static let ash = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark ? UIColor(white: 0.46, alpha: 1) : UIColor(white: 0.52, alpha: 1)
    })

    static var passGradient: LinearGradient {
        LinearGradient(colors: [pass, passDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var emberGradient: LinearGradient {
        LinearGradient(colors: [emberHot, ember], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var backdrop: some View {
        ZStack {
            page
            RadialGradient(colors: [ember.opacity(0.22), ember.opacity(0)],
                           center: UnitPoint(x: 0.88, y: 0.02), startRadius: 6, endRadius: 480)
            LinearGradient(colors: [emberHot.opacity(0.05), .clear],
                           startPoint: .bottomTrailing, endPoint: .topLeading)
        }
        .ignoresSafeArea()
    }

    static let radius: CGFloat = 24
    static let gutter: CGFloat = 20
    static let display = Font.system(size: 56, weight: .bold, design: .rounded)
    static let title = Font.system(size: 17, weight: .semibold)
    static let mono = Font.system(size: 11.5, weight: .regular, design: .monospaced)
    static let micro = Font.system(size: 11.5, weight: .semibold)
}

struct ProbeCard<C: View>: View {
    var pad: CGFloat = 18
    @ViewBuilder var content: C
    var body: some View {
        content
            .padding(pad)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ProbeTheme.card, in: RoundedRectangle(cornerRadius: ProbeTheme.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: ProbeTheme.radius, style: .continuous)
                .strokeBorder(ProbeTheme.hairline, lineWidth: 1))
    }
}

struct ProbeLabel: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(ProbeTheme.micro)
            .tracking(1.5)
            .foregroundStyle(ProbeTheme.inkDim)
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func ok() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warn() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}
