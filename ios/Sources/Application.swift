import SwiftUI

@main
struct WaveLeafApp: App {
    @AppStorage("appearance") private var appearance = 0
    @StateObject private var plugins = PluginStore()
    @StateObject private var library = Player()

    var body: some Scene {
        WindowGroup {
            MusicLibrary()
                .environmentObject(library)
                .environmentObject(plugins)
                .tint(Color.accentInk)
                .preferredColorScheme(appearance == 0 ? nil : appearance == 1 ? .light : .dark)
        }
    }
}
