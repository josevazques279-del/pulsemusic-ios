import SwiftUI

@main
struct PulseMusicApp: App {
    @StateObject private var library = LibraryStore()
    @StateObject private var player = AudioPlayerManager()
    @StateObject private var catalog = VerifiedCatalogService()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(library)
                .environmentObject(player)
                .environmentObject(catalog)
                .preferredColorScheme(.dark)
                .tint(Color.appleMusicRed)
        }
    }
}
