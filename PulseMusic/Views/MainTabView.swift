import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @EnvironmentObject var catalog: VerifiedCatalogService

    @State private var selectedTab: Int = 0
    @State private var showNowPlaying: Bool = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView()
                    .tabItem {
                        Label("Inicio", systemImage: "house.fill")
                    }
                    .tag(0)

                BrowseView()
                    .tabItem {
                        Label("Explorar", systemImage: "square.grid.2x2.fill")
                    }
                    .tag(1)

                LibraryView()
                    .tabItem {
                        Label("Biblioteca", systemImage: "music.note.list")
                    }
                    .tag(2)

                SearchView()
                    .tabItem {
                        Label("Buscar", systemImage: "magnifyingglass")
                    }
                    .tag(3)
            }

            if let track = player.currentTrack {
                MiniPlayerBar(track: track) {
                    showNowPlaying = true
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 54)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showNowPlaying) {
            NowPlayingView()
                .environmentObject(library)
                .environmentObject(player)
                .environmentObject(catalog)
        }
        .task {
            await catalog.loadHomeIfNeeded()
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
            TrackArtworkView(track: track, size: 42, cornerRadius: 7)

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    if track.isVerifiedArtist {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.appleMusicRed)
                    }
                    Text(track.isStream ? "EN VIVO • \(track.artist)" : track.artist)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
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
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 0.6)
        )
        .shadow(color: .black.opacity(0.5), radius: 14, y: 6)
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
    var cornerRadius: CGFloat = 8

    var body: some View {
        if let image = library.artworkImage(for: track) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else if let remoteURL = track.remoteArtworkURL {
            AsyncImage(url: remoteURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                default:
                    placeholderGradient
                }
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            placeholderGradient
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }

    private var placeholderGradient: some View {
        ZStack {
            LinearGradient(
                colors: track.isStream
                    ? [Color.appleMusicRed, Color(hex: "F59E0B")]
                    : [Color.appleMusicRed, Color(hex: "581C87")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: track.isStream ? "dot.radiowaves.left.and.right" : "music.note")
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(.white.opacity(0.92))
        }
    }
}

struct VerifiedBadge: View {
    var size: CGFloat = 13
    var body: some View {
        Image(systemName: "checkmark.seal.fill")
            .font(.system(size: size))
            .foregroundStyle(Color.appleMusicRed)
    }
}
