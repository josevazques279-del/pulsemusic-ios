import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    @State private var searchText: String = ""
    @State private var isImporterPresented: Bool = false
    @State private var trackForPlaylist: Track? = nil

    private var filteredTracks: [Track] {
        library.tracks.filter { track in
            searchText.isEmpty
                || track.title.localizedCaseInsensitiveContains(searchText)
                || track.artist.localizedCaseInsensitiveContains(searchText)
                || track.album.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var favoriteTracks: [Track] {
        library.tracks.filter { $0.isFavorite }
    }

    var body: some View {
        NavigationStack {
            List {
                // Apple Music style red category menu
                Section {
                    NavigationLink {
                        PlaylistsView()
                    } label: {
                        Label("Playlists", systemImage: "music.note.list")
                            .font(.title3)
                    }

                    NavigationLink {
                        PlaylistDetailView(title: "Favoritas", playlist: nil, tracksOverride: favoriteTracks)
                    } label: {
                        Label("Favoritas", systemImage: "star.fill")
                            .font(.title3)
                    }

                    NavigationLink {
                        AllVerifiedArtistsView()
                    } label: {
                        Label("Artistas Verificados", systemImage: "music.mic")
                            .font(.title3)
                    }

                    NavigationLink {
                        RadioView()
                    } label: {
                        Label("Radio en Vivo", systemImage: "dot.radiowaves.left.and.right")
                            .font(.title3)
                    }

                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("Ajustes y Temporizador", systemImage: "slider.horizontal.3")
                            .font(.title3)
                    }
                }
                .foregroundStyle(Color.appleMusicRed)

                // Saved & Local tracks
                Section {
                    if filteredTracks.isEmpty {
                        VStack(spacing: 12) {
                            Text("Agrega canciones verificadas o importa tus archivos MP3/M4A/WAV/FLAC para escucharlos completos sin conexión.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)

                            Button {
                                isImporterPresented = true
                            } label: {
                                Label("Importar música desde Archivos", systemImage: "folder.badge.plus")
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 10)
                                    .background(Color.appleMusicRed, in: Capsule())
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(filteredTracks) { track in
                            Button {
                                player.play(track: track, in: filteredTracks)
                            } label: {
                                HStack(spacing: 12) {
                                    TrackArtworkView(track: track, size: 48, cornerRadius: 8)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(track.title)
                                            .font(.body)
                                            .foregroundStyle(player.currentTrack?.id == track.id ? Color.appleMusicRed : .primary)
                                            .lineLimit(1)
                                        HStack(spacing: 4) {
                                            if track.isVerifiedArtist {
                                                VerifiedBadge(size: 10)
                                            }
                                            Text(track.artist)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    if track.fileName != nil {
                                        Image(systemName: "arrow.down.circle.fill")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    library.deleteTrack(track)
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                                Button {
                                    library.toggleFavorite(track)
                                } label: {
                                    Label("Favorita", systemImage: "star.fill")
                                }
                                .tint(Color.appleMusicRed)
                            }
                            .contextMenu {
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
                                    Label("Eliminar", systemImage: "trash")
                                }
                            }
                        }
                    }
                } header: {
                    Text("Agregado recientemente (\(filteredTracks.count))")
                }

                Color.clear
                    .frame(height: 80)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .navigationTitle("Biblioteca")
            .searchable(text: $searchText, prompt: "Buscar en tu biblioteca")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isImporterPresented = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(Color.appleMusicRed)
                    }
                }
            }
            .fileImporter(
                isPresented: $isImporterPresented,
                allowedContentTypes: [.audio, .mp3, .mpeg4Audio, .wav, .aiff],
                allowsMultipleSelection: true
            ) { result in
                if case .success(let urls) = result {
                    library.importFiles(from: urls)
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
                                .foregroundStyle(Color.appleMusicRed)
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
