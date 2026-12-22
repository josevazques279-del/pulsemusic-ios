import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @State private var selectedTab: Int = 0
    @State private var showNowPlaying: Bool = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                LibraryView()
                    .tabItem {
                        Label("Biblioteca", systemImage: "music.note.list")
                    }
                    .tag(0)

                PlaylistsView()
                    .tabItem {
                        Label("Playlists", systemImage: "rectangle.stack.fill")
                    }
                    .tag(1)

                RadioView()
                    .tabItem {
                        Label("Radio", systemImage: "dot.radiowaves.left.and.right")
                    }
                    .tag(2)

                SettingsView()
                    .tabItem {
                        Label("Ajustes", systemImage: "slider.horizontal.3")
                    }
                    .tag(3)
            }

            if let track = player.currentTrack {
                MiniPlayerBar(track: track) {
                    showNowPlaying = true
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 56)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showNowPlaying) {
            NowPlayingView()
                .environmentObject(library)
                .environmentObject(player)
        }
    }
}

struct MiniPlayerBar: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    let track: Track
    let onTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            TrackArtworkView(track: track, size: 44, cornerRadius: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(track.isStream ? "EN VIVO • \(track.artist)" : track.artist)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                player.togglePlayPause()
            } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
            }

            Button {
                player.nextTrack()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 32, height: 36)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 0.75)
        )
        .shadow(color: .black.opacity(0.45), radius: 12, y: 6)
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
    }
}

struct TrackArtworkView: View {
    @EnvironmentObject var library: LibraryStore
    let track: Track
    var size: CGFloat = 52
    var cornerRadius: CGFloat = 10

    var body: some View {
        if let image = library.artworkImage(for: track) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            ZStack {
                LinearGradient(
                    colors: track.isStream
                        ? [Color(hex: "8B5CF6"), Color(hex: "EC4899")]
                        : [Color(hex: "FA2D48"), Color(hex: "6D28D9")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Image(systemName: track.isStream ? "dot.radiowaves.left.and.right" : "music.note")
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }
}
