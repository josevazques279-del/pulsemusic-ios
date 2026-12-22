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

struct Track: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var title: String
    var artist: String
    var album: String
    var duration: TimeInterval
    var fileName: String?          // Stored inside Documents/Music/
    var streamURLString: String?   // For online radio / streams
    var artworkFileName: String?   // Stored inside Documents/Artwork/
    var isFavorite: Bool
    var dateAdded: Date

    var isStream: Bool {
        streamURLString != nil && fileName == nil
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

    var artworkURL: URL? {
        guard let artworkFileName = artworkFileName else { return nil }
        return LibraryStore.artworkDirectory.appendingPathComponent(artworkFileName)
    }

    init(
        id: UUID = UUID(),
        title: String,
        artist: String = "Artista desconocido",
        album: String = "Sin álbum",
        duration: TimeInterval = 0,
        fileName: String? = nil,
        streamURLString: String? = nil,
        artworkFileName: String? = nil,
        isFavorite: Bool = false,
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
        self.isFavorite = isFavorite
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

    init(id: UUID = UUID(), name: String, genre: String, streamURL: String, colorHex: String = "FA2D48") {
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
            isFavorite: false
        )
    }

    static let defaults: [RadioStation] = [
        RadioStation(
            name: "Groove Salad",
            genre: "Ambient / Chillout",
            streamURL: "https://ice2.somafm.com/groovesalad-128-mp3",
            colorHex: "2DD4BF"
        ),
        RadioStation(
            name: "DEF CON Radio",
            genre: "Electronic / Synth",
            streamURL: "https://ice2.somafm.com/defcon-128-mp3",
            colorHex: "8B5CF6"
        ),
        RadioStation(
            name: "Vaporwaves",
            genre: "Synthwave / Retro",
            streamURL: "https://ice2.somafm.com/vaporwaves-128-mp3",
            colorHex: "EC4899"
        ),
        RadioStation(
            name: "Indie Pop Rocks!",
            genre: "Indie / Alternative",
            streamURL: "https://ice2.somafm.com/indiepop-128-mp3",
            colorHex: "F59E0B"
        ),
        RadioStation(
            name: "Sonic Universe",
            genre: "Nu-Jazz / Avant-Garde",
            streamURL: "https://ice2.somafm.com/sonicuniverse-128-mp3",
            colorHex: "3B82F6"
        ),
        RadioStation(
            name: "Lush",
            genre: "Dreamy / Vocals",
            streamURL: "https://ice2.somafm.com/lush-128-mp3",
            colorHex: "FA2D48"
        )
    ]
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (250, 45, 72)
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
