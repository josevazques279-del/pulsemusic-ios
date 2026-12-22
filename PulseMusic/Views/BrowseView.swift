import SwiftUI

struct BrowseView: View {
    @EnvironmentObject var catalog: VerifiedCatalogService
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    @State private var selectedGenre: RegionalGenre? = nil

    private var filteredArtists: [VerifiedArtist] {
        guard let genre = selectedGenre else {
            return VerifiedCatalogService.verifiedRegionalArtists
        }
        return VerifiedCatalogService.verifiedRegionalArtists.filter { $0.genre == genre }
    }

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    // Sub-genre filter pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            genrePill(title: "Todo Regional", isSelected: selectedGenre == nil) {
                                withAnimation { selectedGenre = nil }
                            }
                            ForEach(RegionalGenre.allCases) { genre in
                                genrePill(title: genre.rawValue, isSelected: selectedGenre == genre) {
                                    withAnimation { selectedGenre = genre }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.top, 4)

                    // Verified Artists Grid
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(selectedGenre?.rawValue ?? "Todos los Cantantes Verificados")
                                .font(.title3.bold())
                            Spacer()
                            Text("\(filteredArtists.count)")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 16)

                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(filteredArtists) { artist in
                                NavigationLink {
                                    ArtistProfileView(artist: artist)
                                } label: {
                                    artistBrowseCard(artist)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // Radio en vivo section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Radio en Vivo")
                                .font(.title3.bold())
                            Spacer()
                            NavigationLink("Ver todas") {
                                RadioView()
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.appleMusicRed)
                        }
                        .padding(.horizontal, 16)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(library.radioStations) { station in
                                    Button {
                                        let all = library.radioStations.map { $0.toTrack() }
                                        player.play(track: station.toTrack(), in: all)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            HStack {
                                                Image(systemName: "dot.radiowaves.left.and.right")
                                                    .font(.title3)
                                                Spacer()
                                                Text("EN VIVO")
                                                    .font(.caption2.bold())
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(.white.opacity(0.22), in: Capsule())
                                            }
                                            Spacer()
                                            Text(station.name)
                                                .font(.headline)
                                                .lineLimit(1)
                                            Text(station.genre)
                                                .font(.caption)
                                                .opacity(0.85)
                                                .lineLimit(1)
                                        }
                                        .foregroundStyle(.white)
                                        .padding(14)
                                        .frame(width: 175, height: 112, alignment: .leading)
                                        .background(
                                            LinearGradient(
                                                colors: [Color(hex: station.colorHex), Color(hex: station.colorHex).opacity(0.55)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                }
                .padding(.bottom, 100)
            }
            .navigationTitle("Explorar")
        }
    }

    private func genrePill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.appleMusicRed : Color.white.opacity(0.11), in: Capsule())
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }

    private func artistBrowseCard(_ artist: VerifiedArtist) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                LinearGradient(
                    colors: [Color(hex: artist.accentHex), Color(hex: artist.accentHex).opacity(0.45)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                if let artStr = catalog.artistArtworkCache[artist.id], let url = URL(string: artStr) {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image.resizable().scaledToFill()
                        }
                    }
                } else {
                    Text(String(artist.name.prefix(2)).uppercased())
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white.opacity(0.35))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                Image(systemName: "checkmark.seal.fill")
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .padding(6)
                    .background(Color.appleMusicRed, in: Circle())
                    .padding(8)
            }
            .frame(height: 120)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(artist.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    VerifiedBadge(size: 11)
                }
                Text(artist.genre.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .task(id: artist.id) {
            await catalog.ensureArtwork(for: artist)
        }
    }
}

struct GenreArtistsListView: View {
    let genre: RegionalGenre

    private var artists: [VerifiedArtist] {
        VerifiedCatalogService.verifiedRegionalArtists.filter { $0.genre == genre }
    }

    var body: some View {
        List(artists) { artist in
            NavigationLink {
                ArtistProfileView(artist: artist)
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: artist.accentHex))
                            .frame(width: 44, height: 44)
                        Text(String(artist.name.prefix(2)).uppercased())
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(artist.name)
                                .font(.headline)
                            VerifiedBadge(size: 13)
                        }
                        Text("Artista verificado • \(genre.rawValue)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.plain)
        .navigationTitle(genre.rawValue)
    }
}

struct AllVerifiedArtistsView: View {
    var body: some View {
        List(VerifiedCatalogService.verifiedRegionalArtists) { artist in
            NavigationLink {
                ArtistProfileView(artist: artist)
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: artist.accentHex))
                            .frame(width: 42, height: 42)
                        Text(String(artist.name.prefix(2)).uppercased())
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(artist.name)
                                .font(.body.weight(.semibold))
                            VerifiedBadge(size: 12)
                        }
                        Text(artist.genre.rawValue)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("Artistas Verificados")
    }
}
