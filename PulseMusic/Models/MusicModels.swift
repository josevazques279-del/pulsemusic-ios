import Foundation
import SwiftUI

enum RepeatMode: String, Codable, CaseIterable {
    case off
    case all
    case one

    var iconName: String {
        switch self {
        case .off: return "repeat"
        case .all: return "repeat"
        case .one: return "repeat.1"
        }
    }

    var next: RepeatMode {
        switch self {
        case .off: return .all
        case .all: return .one
        case .one: return .off
        }
    }
}

enum RegionalGenre: String, Codable, CaseIterable, Identifiable {
    case corridosTumbados = "Corridos Tumbados"
    case banda = "Banda"
    case norteno = "Norteño"
    case sierreno = "Sierreño"
    case mariachi = "Mariachi"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .corridosTumbados: return "El sonido urbano del regional"
        case .banda: return "Sinaloense y romántica"
        case .norteno: return "Acordeón, bajo sexto y clásicos"
        case .sierreno: return "Guitarras, requinto y sentimiento"
        case .mariachi: return "Tradición e íconos de México"
        }
    }

    var iconName: String {
        switch self {
        case .corridosTumbados: return "flame.fill"
        case .banda: return "music.quarternote.3"
        case .norteno: return "guitars.fill"
        case .sierreno: return "music.mic"
        case .mariachi: return "star.fill"
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .corridosTumbados: return [Color(hex: "FA243C"), Color(hex: "7C192A")]
        case .banda: return [Color(hex: "F59E0B"), Color(hex: "B45309")]
        case .norteno: return [Color(hex: "10B981"), Color(hex: "047857")]
        case .sierreno: return [Color(hex: "8B5CF6"), Color(hex: "4C1D95")]
        case .mariachi: return [Color(hex: "E11D48"), Color(hex: "1D4ED8")]
        }
    }
}

struct VerifiedArtist: Identifiable, Codable, Equatable, Hashable {
    let id: String
    let name: String
    let genre: RegionalGenre
    let searchQuery: String
    let accentHex: String
    let isVerified: Bool

    init(name: String, genre: RegionalGenre, searchQuery: String? = nil, accentHex: String = "FA243C") {
        self.id = name.lowercased().replacingOccurrences(of: " ", with: "-")
        self.name = name
        self.genre = genre
        self.searchQuery = searchQuery ?? name
        self.accentHex = accentHex
        self.isVerified = true
    }
}

struct Track: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var title: String
    var artist: String
    var album: String
    var duration: TimeInterval
    var fileName: String?            // Local file inside Documents/Music/
    var streamURLString: String?     // Online preview or radio stream
    var artworkFileName: String?     // Local artwork inside Documents/Artwork/
    var artworkURLString: String?    // Remote high-res Apple Music artwork
    var isFavorite: Bool
    var isVerifiedArtist: Bool
    var isLiveRadio: Bool
    var dateAdded: Date

    var isStream: Bool {
        isLiveRadio
    }

    var isRemotePreview: Bool {
        streamURLString != nil && fileName == nil && !isLiveRadio
    }

    var localFileURL: URL? {
        guard let fileName = fileName else { return nil }
        return LibraryStore.musicDirectory.appendingPathComponent(fileName)
    }

    var playbackURL: URL? {
        if let local = localFileURL {
            return local
        }
        if let stream = streamURLString {
            return URL(string: stream)
        }
        return nil
    }

    var localArtworkURL: URL? {
        guard let artworkFileName = artworkFileName else { return nil }
        return LibraryStore.artworkDirectory.appendingPathComponent(artworkFileName)
    }

    var remoteArtworkURL: URL? {
        guard let artworkURLString = artworkURLString else { return nil }
        return URL(string: artworkURLString)
    }

    init(
        id: UUID = UUID(),
        title: String,
        artist: String = "Artista desconocido",
        album: String = "Sencillo",
        duration: TimeInterval = 0,
        fileName: String? = nil,
        streamURLString: String? = nil,
        artworkFileName: String? = nil,
        artworkURLString: String? = nil,
        isFavorite: Bool = false,
        isVerifiedArtist: Bool = false,
        isLiveRadio: Bool = false,
        dateAdded: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.fileName = fileName
        self.streamURLString = streamURLString
        self.artworkFileName = artworkFileName
        self.artworkURLString = artworkURLString
        self.isFavorite = isFavorite
        self.isVerifiedArtist = isVerifiedArtist
        self.isLiveRadio = isLiveRadio
        self.dateAdded = dateAdded
    }
}

struct Playlist: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var trackIDs: [UUID]
    var createdAt: Date

    init(id: UUID = UUID(), name: String, trackIDs: [UUID] = [], createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.trackIDs = trackIDs
        self.createdAt = createdAt
    }
}

struct RadioStation: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var genre: String
    var streamURL: String
    var colorHex: String

    init(id: UUID = UUID(), name: String, genre: String, streamURL: String, colorHex: String = "FA243C") {
        self.id = id
        self.name = name
        self.genre = genre
        self.streamURL = streamURL
        self.colorHex = colorHex
    }

    func toTrack() -> Track {
        Track(
            id: id,
            title: name,
            artist: genre,
            album: "Radio en vivo",
            duration: 0,
            fileName: nil,
            streamURLString: streamURL,
            artworkFileName: nil,
            artworkURLString: nil,
            isFavorite: false,
            isVerifiedArtist: true,
            isLiveRadio: true
        )
    }

    static let defaults: [RadioStation] = [
        RadioStation(
            name: "La Raza Regional",
            genre: "Regional Mexicano 24/7",
            streamURL: "https://playerservices.streamtheworld.com/api/livestream-redirect/KLAXFM.mp3",
            colorHex: "FA243C"
        ),
        RadioStation(
            name: "Qué Buena Banda",
            genre: "Banda & Norteño",
            streamURL: "https://playerservices.streamtheworld.com/api/livestream-redirect/KBUEFM.mp3",
            colorHex: "F59E0B"
        ),
        RadioStation(
            name: "Groove Salad",
            genre: "Chill / Ambient",
            streamURL: "https://ice2.somafm.com/groovesalad-128-mp3",
            colorHex: "10B981"
        ),
        RadioStation(
            name: "Vaporwaves",
            genre: "Synthwave / Retro",
            streamURL: "https://ice2.somafm.com/vaporwaves-128-mp3",
            colorHex: "8B5CF6"
        )
    ]
}

extension Color {
    static let appleMusicRed = Color(hex: "FA243C")

    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (250, 36, 60)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}

func formatTime(_ seconds: TimeInterval) -> String {
    guard seconds.isFinite && seconds >= 0 else { return "0:00" }
    let total = Int(seconds.rounded(.down))
    let mins = total / 60
    let secs = total % 60
    return String(format: "%d:%02d", mins, secs)
}
