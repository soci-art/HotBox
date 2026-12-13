import SwiftUI

@main
struct HotBoxProbeApp: App {
    var body: some Scene {
        WindowGroup {
            ProbeView()
                .preferredColorScheme(nil)
        }
    }
}
