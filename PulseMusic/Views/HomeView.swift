import SwiftUI

struct HomeView: View {
    @EnvironmentObject var catalog: VerifiedCatalogService
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    private let spotlightArtists = Array(VerifiedCatalogService.verifiedRegionalArtists.prefix(12))

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    // Verified Banner Pill
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(Color.appleMusicRed)
                        Text("Solo Artistas Verificados • Regional Mexicano")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 2)

                    // Apple Music Editorial Cards ("Selección destacada")
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Destacados para ti")
                            .font(.title2.bold())
                            .padding(.horizontal, 16)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(RegionalGenre.allCases) { genre in
                                    NavigationLink {
                                        GenreArtistsListView(genre: genre)
                                    } label: {
                                        editorialGenreCard(genre)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }

                    // Verified Artists Horizontal Circles
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Cantantes Verificados")
                                .font(.title2.bold())
                            Spacer()
                            NavigationLink("Ver todos") {
                                AllVerifiedArtistsView()
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.appleMusicRed)
                        }
                        .padding(.horizontal, 16)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(spotlightArtists) { artist in
                                    NavigationLink {
                                        ArtistProfileView(artist: artist)
                                    } label: {
                                        VerifiedArtistCircleCard(artist: artist)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }

                    // Top Regional Mexicano Tracks
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Top Regional Mexicano")
                                .font(.title2.bold())
                            Spacer()
                            if !catalog.featuredTracks.isEmpty {
                                Button {
                                    player.playAll(catalog.featuredTracks, shuffled: false)
                                } label: {
                                    Label("Reproducir", systemImage: "play.fill")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color.appleMusicRed, in: Capsule())
                                        .foregroundStyle(.white)
                                }
                            }
                        }
                        .padding(.horizontal, 16)

                        if catalog.isLoadingHome && catalog.featuredTracks.isEmpty {
                            HStack {
                                Spacer()
                                ProgressView("Cargando éxitos verificados...")
                                    .padding(.vertical, 32)
                                Spacer()
                            }
                        } else {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(catalog.featuredTracks.enumerated()), id: \.element.id) { index, track in
                                    AppleMusicTrackRow(
                                        track: track,
                                        rank: index + 1,
                                        onTap: {
                                            player.play(track: track, in: catalog.featuredTracks)
                                        }
                                    )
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
            .navigationTitle("Inicio")
            .refreshable {
                catalog.featuredTracks = []
                await catalog.loadHomeIfNeeded()
            }
        }
    }

    private func editorialGenreCard(_ genre: RegionalGenre) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("REGIONAL MEXICANO")
                .font(.caption2.bold())
                .tracking(0.8)
                .foregroundStyle(.secondary)

            Text(genre.rawValue)
                .font(.title3.bold())
                .foregroundStyle(.primary)

            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: genre.gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Image(systemName: genre.iconName)
                    .font(.system(size: 86, weight: .bold))
                    .foregroundStyle(.white.opacity(0.16))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(16)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption)
                        Text("ESENCIALES VERIFICADOS")
                            .font(.caption2.bold())
                            .tracking(0.6)
                    }
                    .foregroundStyle(.white.opacity(0.9))

                    Text(genre.subtitle)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                }
                .padding(16)
            }
            .frame(width: 265, height: 180)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 10, y: 6)
        }
    }
}

struct VerifiedArtistCircleCard: View {
    @EnvironmentObject var catalog: VerifiedCatalogService
    let artist: VerifiedArtist

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .bottomTrailing) {
                if let artStr = catalog.artistArtworkCache[artist.id], let url = URL(string: artStr) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            artistInitialCircle
                        }
                    }
                    .frame(width: 86, height: 86)
                    .clipShape(Circle())
                } else {
                    artistInitialCircle
                }

                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(Color.appleMusicRed)
                    .background(Circle().fill(Color.black).padding(2))
                    .offset(x: 2, y: 2)
            }

            Text(artist.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .frame(width: 92)
        }
        .task(id: artist.id) {
            await catalog.ensureArtwork(for: artist)
        }
    }

    private var artistInitialCircle: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: artist.accentHex), Color(hex: artist.accentHex).opacity(0.45)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Text(String(artist.name.prefix(2)).uppercased())
                .font(.title2.bold())
                .foregroundStyle(.white)
        }
        .frame(width: 86, height: 86)
        .clipShape(Circle())
    }
}

struct AppleMusicTrackRow: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    let track: Track
    var rank: Int? = nil
    let onTap: () -> Void

    var body: some View {
        let isCurrent = player.currentTrack?.title == track.title && player.currentTrack?.artist == track.artist
        let isFav = library.isFavorite(track)

        Button(action: onTap) {
            HStack(spacing: 12) {
                if let rank = rank {
                    Text("\(rank)")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(rank <= 3 ? Color.appleMusicRed : .secondary)
                        .frame(width: 22, alignment: .center)
                }

                TrackArtworkView(track: track, size: 50, cornerRadius: 8)

                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(.body.weight(isCurrent ? .semibold : .regular))
                        .foregroundStyle(isCurrent ? Color.appleMusicRed : .primary)
                        .lineLimit(1)

                    HStack(spacing: 4) {
                        if track.isVerifiedArtist {
                            VerifiedBadge(size: 11)
                        }
                        Text(track.artist)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if isCurrent && player.isPlaying {
                    Image(systemName: "waveform")
                        .font(.subheadline)
                        .foregroundStyle(Color.appleMusicRed)
                }

                Menu {
                    Button {
                        onTap()
                    } label: {
                        Label("Reproducir", systemImage: "play.fill")
                    }

                    Button {
                        library.addCatalogTrackToLibrary(track)
                    } label: {
                        Label(library.isSaved(track) ? "En tu Biblioteca" : "Añadir a Biblioteca", systemImage: library.isSaved(track) ? "checkmark" : "plus")
                    }

                    Button {
                        library.toggleFavorite(track)
                    } label: {
                        Label(isFav ? "Quitar de Favoritas" : "Favorita", systemImage: isFav ? "star.slash" : "star.fill")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .frame(width: 30, height: 30)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
