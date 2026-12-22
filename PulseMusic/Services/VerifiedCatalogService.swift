import Foundation
import SwiftUI

@MainActor
final class VerifiedCatalogService: ObservableObject {
    @Published var featuredTracks: [Track] = []
    @Published var artistTracksCache: [String: [Track]] = [:]
    @Published var artistArtworkCache: [String: String] = [:]
    @Published var searchResults: [Track] = []
    @Published var isLoadingHome: Bool = false
    @Published var isSearching: Bool = false

    // Curated roster of Verified Regional Mexicano artists across all sub-genres
    nonisolated static let verifiedRegionalArtists: [VerifiedArtist] = [
        // Corridos Tumbados & Bélicos
        VerifiedArtist(name: "Peso Pluma", genre: .corridosTumbados, accentHex: "FA243C"),
        VerifiedArtist(name: "Natanael Cano", genre: .corridosTumbados, accentHex: "E11D48"),
        VerifiedArtist(name: "Junior H", genre: .corridosTumbados, accentHex: "6366F1"),
        VerifiedArtist(name: "Fuerza Regida", genre: .corridosTumbados, accentHex: "F97316"),
        VerifiedArtist(name: "Tito Double P", genre: .corridosTumbados, accentHex: "DC2626"),
        VerifiedArtist(name: "Gabito Ballesteros", genre: .corridosTumbados, accentHex: "8B5CF6"),
        VerifiedArtist(name: "Oscar Maydon", genre: .corridosTumbados, accentHex: "EC4899"),
        VerifiedArtist(name: "Luis R Conriquez", genre: .corridosTumbados, accentHex: "EA580C"),
        VerifiedArtist(name: "Xavi", genre: .corridosTumbados, accentHex: "14B8A6"),
        VerifiedArtist(name: "Eslabón Armado", genre: .corridosTumbados, accentHex: "A855F7"),
        VerifiedArtist(name: "Chino Pacas", genre: .corridosTumbados, accentHex: "EF4444"),
        VerifiedArtist(name: "Neton Vega", genre: .corridosTumbados, accentHex: "F43F5E"),
        VerifiedArtist(name: "Marca Registrada", genre: .corridosTumbados, searchQuery: "Grupo Marca Registrada", accentHex: "2563EB"),
        VerifiedArtist(name: "Iván Cornejo", genre: .corridosTumbados, accentHex: "7C3AED"),

        // Banda
        VerifiedArtist(name: "Banda MS", genre: .banda, searchQuery: "Banda MS de Sergio Lizarraga", accentHex: "D97706"),
        VerifiedArtist(name: "Julión Álvarez", genre: .banda, searchQuery: "Julion Alvarez y su Norteno Banda", accentHex: "B45309"),
        VerifiedArtist(name: "La Arrolladora", genre: .banda, searchQuery: "La Arrolladora Banda El Limon", accentHex: "EAB308"),
        VerifiedArtist(name: "Banda El Recodo", genre: .banda, accentHex: "CA8A04"),
        VerifiedArtist(name: "La Adictiva", genre: .banda, accentHex: "F59E0B"),
        VerifiedArtist(name: "Banda Los Recoditos", genre: .banda, accentHex: "EA580C"),
        VerifiedArtist(name: "El Fantasma", genre: .banda, accentHex: "9A3412"),

        // Norteño
        VerifiedArtist(name: "Grupo Frontera", genre: .norteno, accentHex: "10B981"),
        VerifiedArtist(name: "Los Tigres del Norte", genre: .norteno, accentHex: "059669"),
        VerifiedArtist(name: "Alfredo Olivas", genre: .norteno, accentHex: "0D9488"),
        VerifiedArtist(name: "Edén Muñoz", genre: .norteno, accentHex: "0284C7"),
        VerifiedArtist(name: "Intocable", genre: .norteno, accentHex: "16A34A"),
        VerifiedArtist(name: "Calibre 50", genre: .norteno, accentHex: "047857"),
        VerifiedArtist(name: "Los Tucanes de Tijuana", genre: .norteno, accentHex: "15803D"),
        VerifiedArtist(name: "Ramón Ayala", genre: .norteno, searchQuery: "Ramon Ayala y Sus Bravos del Norte", accentHex: "0F766E"),
        VerifiedArtist(name: "Pesado", genre: .norteno, searchQuery: "Grupo Pesado", accentHex: "065F46"),
        VerifiedArtist(name: "Los Huracanes del Norte", genre: .norteno, accentHex: "0E7490"),

        // Sierreño
        VerifiedArtist(name: "Christian Nodal", genre: .sierreno, accentHex: "9333EA"),
        VerifiedArtist(name: "Carín León", genre: .sierreno, accentHex: "7E22CE"),
        VerifiedArtist(name: "Virlán García", genre: .sierreno, accentHex: "6D28D9"),
        VerifiedArtist(name: "Ariel Camacho", genre: .sierreno, searchQuery: "Ariel Camacho y Los Plebes del Rancho", accentHex: "5B21B6"),
        VerifiedArtist(name: "Marca MP", genre: .sierreno, accentHex: "A21CAF"),
        VerifiedArtist(name: "Alta Consigna", genre: .sierreno, accentHex: "4F46E5"),

        // Mariachi & Clásicos
        VerifiedArtist(name: "Vicente Fernández", genre: .mariachi, accentHex: "BE123C"),
        VerifiedArtist(name: "Alejandro Fernández", genre: .mariachi, accentHex: "9F1239"),
        VerifiedArtist(name: "Pepe Aguilar", genre: .mariachi, accentHex: "1D4ED8"),
        VerifiedArtist(name: "Ángela Aguilar", genre: .mariachi, accentHex: "DB2777"),
        VerifiedArtist(name: "Juan Gabriel", genre: .mariachi, accentHex: "C026D3"),
        VerifiedArtist(name: "Antonio Aguilar", genre: .mariachi, accentHex: "B91C1C")
    ]

    // Blocked keywords to guarantee NO unofficial covers, karaoke, or tribute uploads
    nonisolated private static let blockedKeywords: [String] = [
        "karaoke", "tribute", "tributo", "originally performed", "in the style of",
        "cover band", "ringtone", "lullaby", "8-bit", "piano version", "made famous by"
    ]

    nonisolated private static let verifiedNormalizedNames: [String] = verifiedRegionalArtists.map {
        normalize($0.name)
    }

    nonisolated static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    nonisolated static func isVerifiedRegionalArtistName(_ artistName: String) -> Bool {
        let norm = normalize(artistName)
        return verifiedNormalizedNames.contains { verified in
            norm.contains(verified) || verified.contains(norm)
        }
    }

    nonisolated static func isCleanOfficialTrack(title: String, artist: String, album: String) -> Bool {
        let combined = normalize("\(title) \(artist) \(album)")
        for bad in blockedKeywords {
            if combined.contains(bad) { return false }
        }
        return true
    }

    private struct ITunesResponse: Decodable {
        let results: [ITunesItem]
    }

    private struct ITunesItem: Decodable {
        let trackId: Int?
        let artistId: Int?
        let trackName: String?
        let artistName: String?
        let collectionName: String?
        let previewUrl: String?
        let artworkUrl100: String?
        let trackTimeMillis: Double?
    }

    func loadHomeIfNeeded() async {
        guard featuredTracks.isEmpty else { return }
        isLoadingHome = true
        defer { isLoadingHome = false }

        let spotlightArtists = [
            "Peso Pluma",
            "Natanael Cano",
            "Junior H",
            "Fuerza Regida",
            "Carin Leon",
            "Christian Nodal",
            "Grupo Frontera",
            "Banda MS"
        ]

        var collected: [Track] = []
        for artistName in spotlightArtists {
            let tracks = await fetchTracks(query: artistName, limit: 6, regionalOnly: true)
            if let firstArt = tracks.first?.artworkURLString {
                if let match = Self.verifiedRegionalArtists.first(where: { Self.normalize($0.name) == Self.normalize(artistName) }) {
                    artistArtworkCache[match.id] = firstArt
                }
            }
            collected.append(contentsOf: tracks.prefix(3))
        }

        // Deduplicate by title + artist
        var seen = Set<String>()
        featuredTracks = collected.filter { track in
            let key = Self.normalize("\(track.title)-\(track.artist)")
            if seen.contains(key) { return false }
            seen.insert(key)
            return true
        }
    }

    func loadTracks(for artist: VerifiedArtist) async -> [Track] {
        if let cached = artistTracksCache[artist.id], !cached.isEmpty {
            return cached
        }
        let fetched = await fetchTracks(query: artist.searchQuery, limit: 25, regionalOnly: false, exactArtistFilter: artist.name)
        artistTracksCache[artist.id] = fetched
        if let art = fetched.first?.artworkURLString {
            artistArtworkCache[artist.id] = art
        }
        return fetched
    }

    func ensureArtwork(for artist: VerifiedArtist) async {
        if artistArtworkCache[artist.id] != nil { return }
        let fetched = await fetchTracks(query: artist.searchQuery, limit: 3, regionalOnly: false, exactArtistFilter: artist.name)
        if let art = fetched.first?.artworkURLString {
            artistArtworkCache[artist.id] = art
        }
    }

    func search(query: String, regionalOnly: Bool) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            searchResults = []
            return
        }
        isSearching = true
        defer { isSearching = false }
        searchResults = await fetchTracks(query: trimmed, limit: 35, regionalOnly: regionalOnly)
    }

    private func fetchTracks(
        query: String,
        limit: Int,
        regionalOnly: Bool,
        exactArtistFilter: String? = nil
    ) async -> [Track] {
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://itunes.apple.com/search?term=\(encoded)&country=MX&media=music&entity=song&limit=\(limit)") else {
            return []
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(ITunesResponse.self, from: data)
            let normExact = exactArtistFilter.map { Self.normalize($0) }

            var results: [Track] = []
            var seen = Set<String>()

            for item in decoded.results {
                guard let title = item.trackName,
                      let artist = item.artistName,
                      let preview = item.previewUrl,
                      item.artistId != nil else { continue }

                let album = item.collectionName ?? "Sencillo"
                guard Self.isCleanOfficialTrack(title: title, artist: artist, album: album) else { continue }

                let normArtist = Self.normalize(artist)
                if let exact = normExact {
                    if !normArtist.contains(exact) && !exact.contains(normArtist) {
                        continue
                    }
                } else if regionalOnly {
                    if !Self.isVerifiedRegionalArtistName(artist) {
                        continue
                    }
                }

                let dedupKey = Self.normalize("\(title)-\(artist)")
                if seen.contains(dedupKey) { continue }
                seen.insert(dedupKey)

                let highResArt = item.artworkUrl100?.replacingOccurrences(of: "100x100bb", with: "600x600bb")
                let durationSec: TimeInterval = 30.0

                results.append(Track(
                    title: title,
                    artist: artist,
                    album: album,
                    duration: durationSec,
                    fileName: nil,
                    streamURLString: preview,
                    artworkFileName: nil,
                    artworkURLString: highResArt,
                    isFavorite: false,
                    isVerifiedArtist: true,
                    isLiveRadio: false
                ))
            }
            return results
        } catch {
            return []
        }
    }
}
