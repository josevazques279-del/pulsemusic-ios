import SwiftUI

@main
struct PulseMusicApp: App {
    @StateObject private var library = LibraryStore()
    @StateObject private var player = AudioPlayerManager()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(library)
                .environmentObject(player)
                .preferredColorScheme(.dark)
                .tint(Color(hex: "FA2D48"))
        }
    }
}
