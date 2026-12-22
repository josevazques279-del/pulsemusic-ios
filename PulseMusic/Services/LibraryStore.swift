import Foundation
import AVFoundation
import UIKit
import SwiftUI

@MainActor
final class LibraryStore: ObservableObject {
    @Published var tracks: [Track] = []
    @Published var playlists: [Playlist] = []
    @Published var radioStations: [RadioStation] = []
    @Published var isImporting: Bool = false
    @Published var lastErrorMessage: String?

    static let supportedExtensions: Set<String> = [
        "mp3", "m4a", "wav", "flac", "aac", "aiff", "aif", "caf", "alac", "mp4"
    ]

    nonisolated static var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    nonisolated static var musicDirectory: URL {
        let dir = documentsDirectory.appendingPathComponent("Music", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    nonisolated static var artworkDirectory: URL {
        let dir = documentsDirectory.appendingPathComponent("Artwork", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var metadataFileURL: URL {
        Self.documentsDirectory.appendingPathComponent("pulsemusic_library.json")
    }

    private struct SavedState: Codable {
        var tracks: [Track]
        var playlists: [Playlist]
        var radioStations: [RadioStation]
    }

    init() {
        _ = Self.musicDirectory
        _ = Self.artworkDirectory
        loadState()
        Task {
            await scanDocumentsMusicFolder()
        }
    }

    func loadState() {
        guard let data = try? Data(contentsOf: metadataFileURL),
              let decoded = try? JSONDecoder().decode(SavedState.self, from: data) else {
            self.radioStations = RadioStation.defaults
            saveState()
            return
        }
        self.tracks = decoded.tracks.filter { track in
            if let url = track.localFileURL {
                return FileManager.default.fileExists(atPath: url.path)
            }
            return true
        }
        self.playlists = decoded.playlists
        self.radioStations = decoded.radioStations.isEmpty ? RadioStation.defaults : decoded.radioStations
    }

    func saveState() {
        let state = SavedState(tracks: tracks, playlists: playlists, radioStations: radioStations)
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: metadataFileURL, options: [.atomic])
        }
    }

    func isSaved(_ track: Track) -> Bool {
        tracks.contains { existing in
            existing.id == track.id ||
            (existing.title.caseInsensitiveCompare(track.title) == .orderedSame &&
             existing.artist.caseInsensitiveCompare(track.artist) == .orderedSame)
        }
    }

    func isFavorite(_ track: Track) -> Bool {
        tracks.first(where: {
            $0.id == track.id ||
            ($0.title.caseInsensitiveCompare(track.title) == .orderedSame &&
             $0.artist.caseInsensitiveCompare(track.artist) == .orderedSame)
        })?.isFavorite ?? false
    }

    func addCatalogTrackToLibrary(_ track: Track) {
        guard !isSaved(track) else { return }
        tracks.insert(track, at: 0)
        saveState()
    }

    func toggleFavorite(_ track: Track) {
        if let idx = tracks.firstIndex(where: {
            $0.id == track.id ||
            ($0.title.caseInsensitiveCompare(track.title) == .orderedSame &&
             $0.artist.caseInsensitiveCompare(track.artist) == .orderedSame)
        }) {
            tracks[idx].isFavorite.toggle()
            saveState()
        } else {
            var copy = track
            copy.isFavorite = true
            tracks.insert(copy, at: 0)
            saveState()
        }
    }

    func importFiles(from urls: [URL]) {
        guard !urls.isEmpty else { return }
        isImporting = true
        lastErrorMessage = nil

        Task {
            var importedCount = 0
            for sourceURL in urls {
                let accessed = sourceURL.startAccessingSecurityScopedResource()
                defer {
                    if accessed { sourceURL.stopAccessingSecurityScopedResource() }
                }

                let ext = sourceURL.pathExtension.lowercased()
                guard Self.supportedExtensions.contains(ext) else { continue }

                let sanitizedBase = sourceURL.deletingPathExtension().lastPathComponent
                var destName = "\(sanitizedBase).\(ext)"
                var destURL = Self.musicDirectory.appendingPathComponent(destName)

                if FileManager.default.fileExists(atPath: destURL.path) {
                    let uniqueSuffix = UUID().uuidString.prefix(6)
                    destName = "\(sanitizedBase)_\(uniqueSuffix).\(ext)"
                    destURL = Self.musicDirectory.appendingPathComponent(destName)
                }

                do {
                    try FileManager.default.copyItem(at: sourceURL, to: destURL)
                    let track = await extractMetadata(for: destURL, fileName: destName)
                    tracks.insert(track, at: 0)
                    importedCount += 1
                } catch {
                    lastErrorMessage = "No se pudo importar \(sourceURL.lastPathComponent): \(error.localizedDescription)"
                }
            }

            if importedCount > 0 {
                saveState()
            }
            isImporting = false
        }
    }

    func scanDocumentsMusicFolder() async {
        let fm = FileManager.default
        let existingFileNames = Set(tracks.compactMap { $0.fileName })
        let candidateDirs = [Self.musicDirectory, Self.documentsDirectory]
        var addedAny = false

        for dir in candidateDirs {
            guard let items = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { continue }
            for itemURL in items {
                let ext = itemURL.pathExtension.lowercased()
                guard Self.supportedExtensions.contains(ext) else { continue }

                var finalURL = itemURL
                let fileName = itemURL.lastPathComponent

                if dir == Self.documentsDirectory {
                    let movedURL = Self.musicDirectory.appendingPathComponent(fileName)
                    if !fm.fileExists(atPath: movedURL.path) {
                        if (try? fm.moveItem(at: itemURL, to: movedURL)) != nil {
                            finalURL = movedURL
                        }
                    } else {
                        continue
                    }
                }

                if !existingFileNames.contains(fileName) {
                    let track = await extractMetadata(for: finalURL, fileName: fileName)
                    tracks.append(track)
                    addedAny = true
                }
            }
        }

        if addedAny {
            saveState()
        }
    }

    private func extractMetadata(for url: URL, fileName: String) async -> Track {
        let asset = AVURLAsset(url: url)
        var title = url.deletingPathExtension().lastPathComponent
        var artist = "Artista desconocido"
        var album = "Biblioteca local"
        var duration: TimeInterval = 0
        var artworkFileName: String? = nil

        if let cmDuration = try? await asset.load(.duration) {
            let secs = CMTimeGetSeconds(cmDuration)
            if secs.isFinite && secs > 0 {
                duration = secs
            }
        }

        if let metadata = try? await asset.load(.commonMetadata) {
            for item in metadata {
                guard let key = item.commonKey else { continue }
                switch key {
                case .commonKeyTitle:
                    if let val = try? await item.load(.stringValue), !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        title = val
                    }
                case .commonKeyArtist:
                    if let val = try? await item.load(.stringValue), !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        artist = val
                    }
                case .commonKeyAlbumName:
                    if let val = try? await item.load(.stringValue), !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        album = val
                    }
                case .commonKeyArtwork:
                    if let data = try? await item.load(.dataValue), let img = UIImage(data: data) {
                        let artName = "\(UUID().uuidString).jpg"
                        let artURL = Self.artworkDirectory.appendingPathComponent(artName)
                        if let jpeg = img.jpegData(compressionQuality: 0.8) {
                            try? jpeg.write(to: artURL)
                            artworkFileName = artName
                        }
                    }
                default:
                    break
                }
            }
        }

        let verified = VerifiedCatalogService.isVerifiedRegionalArtistName(artist)
        return Track(
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            fileName: fileName,
            artworkFileName: artworkFileName,
            isVerifiedArtist: verified
        )
    }

    func deleteTrack(_ track: Track) {
        if let url = track.localFileURL {
            try? FileManager.default.removeItem(at: url)
        }
        if let artURL = track.localArtworkURL {
            try? FileManager.default.removeItem(at: artURL)
        }
        tracks.removeAll { $0.id == track.id }
        for i in playlists.indices {
            playlists[i].trackIDs.removeAll { $0 == track.id }
        }
        saveState()
    }

    func createPlaylist(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        playlists.insert(Playlist(name: trimmed), at: 0)
        saveState()
    }

    func deletePlaylist(_ playlist: Playlist) {
        playlists.removeAll { $0.id == playlist.id }
        saveState()
    }

    func addTrack(_ track: Track, to playlist: Playlist) {
        if !isSaved(track) {
            tracks.insert(track, at: 0)
        }
        guard let idx = playlists.firstIndex(where: { $0.id == playlist.id }) else { return }
        if !playlists[idx].trackIDs.contains(track.id) {
            playlists[idx].trackIDs.append(track.id)
            saveState()
        }
    }

    func removeTrack(_ track: Track, from playlist: Playlist) {
        guard let idx = playlists.firstIndex(where: { $0.id == playlist.id }) else { return }
        playlists[idx].trackIDs.removeAll { $0 == track.id }
        saveState()
    }

    func tracks(in playlist: Playlist) -> [Track] {
        playlist.trackIDs.compactMap { id in
            tracks.first(where: { $0.id == id })
        }
    }

    func addRadioStation(name: String, genre: String, url: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, URL(string: trimmedURL) != nil else { return }
        let colors = ["FA243C", "8B5CF6", "10B981", "F59E0B", "3B82F6", "EC4899"]
        let station = RadioStation(
            name: trimmedName,
            genre: genre.isEmpty ? "Stream personalizado" : genre,
            streamURL: trimmedURL,
            colorHex: colors.randomElement() ?? "FA243C"
        )
        radioStations.insert(station, at: 0)
        saveState()
    }

    func deleteRadioStation(_ station: RadioStation) {
        radioStations.removeAll { $0.id == station.id }
        saveState()
    }

    func totalStorageBytes() -> Int64 {
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(at: Self.musicDirectory, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        return items.reduce(0) { sum, url in
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            return sum + Int64(size)
        }
    }

    func artworkImage(for track: Track) -> UIImage? {
        guard let url = track.localArtworkURL,
              let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
}
