import SwiftUI

struct ArtistProfileView: View {
    @EnvironmentObject var catalog: VerifiedCatalogService
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    let artist: VerifiedArtist
    @State private var tracks: [Track] = []
    @State private var isLoading: Bool = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Apple Music Hero Banner
                ZStack(alignment: .bottomLeading) {
                    LinearGradient(
                        colors: [Color(hex: artist.accentHex), Color(hex: "0D0D12")],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    if let artStr = catalog.artistArtworkCache[artist.id], let url = URL(string: artStr) {
                        AsyncImage(url: url) { phase in
                            if case .success(let img) = phase {
                                img
                                    .resizable()
                                    .scaledToFill()
                                    .overlay(
                                        LinearGradient(
                                            colors: [.clear, .black.opacity(0.85)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(Color.appleMusicRed)
                            Text("ARTISTA VERIFICADO")
                                .font(.caption2.bold())
                                .tracking(1.0)
                                .foregroundStyle(.white.opacity(0.9))
                        }

                        Text(artist.name)
                            .font(.largeTitle.bold())
                            .foregroundStyle(.white)

                        Text(artist.genre.rawValue)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(20)
                }
                .frame(height: 260)
                .clipped()

                // Play & Shuffle Apple Music buttons
                HStack(spacing: 12) {
                    Button {
                        player.playAll(tracks, shuffled: false)
                    } label: {
                        Label("Reproducir", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.appleMusicRed, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(tracks.isEmpty)

                    Button {
                        player.playAll(tracks, shuffled: true)
                    } label: {
                        Label("Aleatorio", systemImage: "shuffle")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(Color.appleMusicRed)
                    }
                    .buttonStyle(.plain)
                    .disabled(tracks.isEmpty)
                }
                .padding(.horizontal, 16)

                // Top Canciones
                VStack(alignment: .leading, spacing: 8) {
                    Text("Top Canciones")
                        .font(.title3.bold())
                        .padding(.horizontal, 16)

                    if isLoading {
                        HStack {
                            Spacer()
                            ProgressView("Cargando catálogo verificado...")
                                .padding(.vertical, 36)
                            Spacer()
                        }
                    } else if tracks.isEmpty {
                        Text("No se pudieron cargar canciones. Verifica tu conexión a internet.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                                AppleMusicTrackRow(track: track, rank: index + 1) {
                                    player.play(track: track, in: tracks)
                                }
                                Divider()
                                    .padding(.leading, 76)
                                    .opacity(0.35)
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 100)
        }
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            isLoading = true
            tracks = await catalog.loadTracks(for: artist)
            isLoading = false
        }
    }
}
