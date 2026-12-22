import SwiftUI

struct SearchView: View {
    @EnvironmentObject var catalog: VerifiedCatalogService
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    @State private var query: String = ""
    @State private var regionalOnly: Bool = true
    @State private var searchTask: Task<Void, Never>? = nil

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var matchingArtists: [VerifiedArtist] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let norm = VerifiedCatalogService.normalize(trimmed)
        return VerifiedCatalogService.verifiedRegionalArtists.filter {
            VerifiedCatalogService.normalize($0.name).contains(norm) ||
            VerifiedCatalogService.normalize($0.genre.rawValue).contains(norm)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Verified filter toggle
                    HStack {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(Color.appleMusicRed)
                        Text("Solo Regional Mexicano verificado")
                            .font(.subheadline)
                        Spacer()
                        Toggle("", isOn: $regionalOnly)
                            .labelsHidden()
                            .tint(Color.appleMusicRed)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.horizontal, 16)

                    if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        // Apple Music Category Grid
                        Text("Explorar categorías")
                            .font(.title3.bold())
                            .padding(.horizontal, 16)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(RegionalGenre.allCases) { genre in
                                NavigationLink {
                                    GenreArtistsListView(genre: genre)
                                } label: {
                                    ZStack(alignment: .bottomLeading) {
                                        LinearGradient(
                                            colors: genre.gradientColors,
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                        Image(systemName: genre.iconName)
                                            .font(.system(size: 40))
                                            .foregroundStyle(.white.opacity(0.22))
                                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                                            .padding(12)
                                        Text(genre.rawValue)
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                            .padding(14)
                                    }
                                    .frame(height: 100)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    } else {
                        // Matching Verified Artists
                        if !matchingArtists.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Artistas Verificados")
                                    .font(.headline)
                                    .padding(.horizontal, 16)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 14) {
                                        ForEach(matchingArtists) { artist in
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
                        }

                        // Matching Verified Tracks
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Canciones Verificadas")
                                .font(.headline)
                                .padding(.horizontal, 16)

                            if catalog.isSearching {
                                HStack {
                                    Spacer()
                                    ProgressView("Buscando...")
                                        .padding(.vertical, 28)
                                    Spacer()
                                }
                            } else if catalog.searchResults.isEmpty {
                                Text("No se encontraron canciones verificadas para \"\(query)\".")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                            } else {
                                LazyVStack(spacing: 0) {
                                    ForEach(catalog.searchResults) { track in
                                        AppleMusicTrackRow(track: track) {
                                            player.play(track: track, in: catalog.searchResults)
                                        }
                                        Divider()
                                            .padding(.leading, 76)
                                            .opacity(0.35)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 100)
            }
            .navigationTitle("Buscar")
            .searchable(text: $query, prompt: "Artistas verificados, corridos, banda...")
            .onChange(of: query) { newValue in
                triggerSearch(text: newValue)
            }
            .onChange(of: regionalOnly) { _ in
                triggerSearch(text: query)
            }
        }
    }

    private func triggerSearch(text: String) {
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            await catalog.search(query: text, regionalOnly: regionalOnly)
        }
    }
}
