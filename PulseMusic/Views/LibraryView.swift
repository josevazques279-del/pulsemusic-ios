import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    @State private var searchText: String = ""
    @State private var showFavoritesOnly: Bool = false
    @State private var isImporterPresented: Bool = false
    @State private var trackForPlaylist: Track? = nil

    private var filteredTracks: [Track] {
        library.tracks.filter { track in
            let matchesFav = !showFavoritesOnly || track.isFavorite
            let matchesSearch = searchText.isEmpty
                || track.title.localizedCaseInsensitiveContains(searchText)
                || track.artist.localizedCaseInsensitiveContains(searchText)
                || track.album.localizedCaseInsensitiveContains(searchText)
            return matchesFav && matchesSearch
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if library.tracks.isEmpty {
                    emptyStateView
                } else {
                    List {
                        Section {
                            HStack(spacing: 12) {
                                Button {
                                    player.playAll(filteredTracks, shuffled: false)
                                } label: {
                                    Label("Reproducir", systemImage: "play.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(Color(hex: "FA2D48"), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    player.playAll(filteredTracks, shuffled: true)
                                } label: {
                                    Label("Aleatorio", systemImage: "shuffle")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)
                            }
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        }

                        Section {
                            ForEach(filteredTracks) { track in
                                trackRow(track)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            library.deleteTrack(track)
                                        } label: {
                                            Label("Eliminar", systemImage: "trash")
                                        }

                                        Button {
                                            library.toggleFavorite(track)
                                        } label: {
                                            Label(
                                                track.isFavorite ? "Quitar" : "Favorita",
                                                systemImage: track.isFavorite ? "heart.slash" : "heart.fill"
                                            )
                                        }
                                        .tint(.pink)
                                    }
                                    .contextMenu {
                                        Button {
                                            player.play(track: track, in: filteredTracks)
                                        } label: {
                                            Label("Reproducir ahora", systemImage: "play.fill")
                                        }

                                        Button {
                                            library.toggleFavorite(track)
                                        } label: {
                                            Label(
                                                track.isFavorite ? "Quitar de favoritas" : "Marcar como favorita",
                                                systemImage: track.isFavorite ? "heart.slash" : "heart"
                                            )
                                        }

                                        if !library.playlists.isEmpty {
                                            Button {
                                                trackForPlaylist = track
                                            } label: {
                                                Label("Añadir a playlist...", systemImage: "text.badge.plus")
                                            }
                                        }

                                        Button(role: .destructive) {
                                            library.deleteTrack(track)
                                        } label: {
                                            Label("Eliminar archivo", systemImage: "trash")
                                        }
                                    }
                            }
                        } header: {
                            HStack {
                                Text(showFavoritesOnly ? "Favoritas (\(filteredTracks.count))" : "Canciones (\(filteredTracks.count))")
                                Spacer()
                            }
                        }

                        // Spacer for mini player
                        Color.clear
                            .frame(height: 76)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Biblioteca")
            .searchable(text: $searchText, prompt: "Buscar canción, artista o álbum")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        withAnimation { showFavoritesOnly.toggle() }
                    } label: {
                        Image(systemName: showFavoritesOnly ? "heart.fill" : "heart")
                            .foregroundStyle(showFavoritesOnly ? Color(hex: "FA2D48") : .primary)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isImporterPresented = true
                    } label: {
                        Label("Importar", systemImage: "plus.circle.fill")
                    }
                }
            }
            .fileImporter(
                isPresented: $isImporterPresented,
                allowedContentTypes: [.audio, .mp3, .mpeg4Audio, .wav, .aiff],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    library.importFiles(from: urls)
                case .failure(let error):
                    library.lastErrorMessage = error.localizedDescription
                }
            }
            .sheet(item: $trackForPlaylist) { track in
                AddToPlaylistSheet(track: track)
                    .environmentObject(library)
            }
            .refreshable {
                await library.scanDocumentsMusicFolder()
            }
        }
    }

    private func trackRow(_ track: Track) -> some View {
        let isCurrent = player.currentTrack?.id == track.id
        return Button {
            player.play(track: track, in: filteredTracks)
        } label: {
            HStack(spacing: 12) {
                TrackArtworkView(track: track, size: 50, cornerRadius: 9)

                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(.body.weight(isCurrent ? .semibold : .regular))
                        .foregroundStyle(isCurrent ? Color(hex: "FA2D48") : .primary)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        if track.isFavorite {
                            Image(systemName: "heart.fill")
                                .font(.caption2)
                                .foregroundStyle(Color(hex: "FA2D48"))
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
                        .foregroundStyle(Color(hex: "FA2D48"))
                } else if track.duration > 0 {
                    Text(formatTime(track.duration))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color(hex: "FA2D48").opacity(0.15))
                    .frame(width: 100, height: 100)
                Image(systemName: "music.note.house.fill")
                    .font(.system(size: 42))
                    .foregroundStyle(Color(hex: "FA2D48"))
            }

            VStack(spacing: 8) {
                Text("Tu biblioteca está vacía")
                    .font(.title3.bold())
                Text("Importa archivos MP3, M4A, WAV o FLAC desde la app Archivos de tu iPhone, o copia música directamente a la carpeta PulseMusic.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button {
                isImporterPresented = true
            } label: {
                Label("Importar música desde Archivos", systemImage: "folder.badge.plus")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(Color(hex: "FA2D48"), in: Capsule())
                    .foregroundStyle(.white)
            }
        }
        .padding(.bottom, 80)
    }
}

struct AddToPlaylistSheet: View {
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) var dismiss
    let track: Track

    var body: some View {
        NavigationStack {
            List {
                ForEach(library.playlists) { playlist in
                    Button {
                        library.addTrack(track, to: playlist)
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "music.note.list")
                                .foregroundStyle(Color(hex: "FA2D48"))
                            Text(playlist.name)
                                .foregroundStyle(.primary)
                            Spacer()
                            Text("\(playlist.trackIDs.count)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Añadir a playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}
