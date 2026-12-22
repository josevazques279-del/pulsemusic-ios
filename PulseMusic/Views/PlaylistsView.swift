import SwiftUI

struct PlaylistsView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    @State private var showCreateAlert: Bool = false
    @State private var newPlaylistName: String = ""

    private var favoriteTracks: [Track] {
        library.tracks.filter { $0.isFavorite }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Inteligentes") {
                    NavigationLink {
                        PlaylistDetailView(
                            title: "Favoritas",
                            playlist: nil,
                            tracksOverride: favoriteTracks
                        )
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(LinearGradient(colors: [Color(hex: "FA2D48"), Color(hex: "FF7A59")], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 52, height: 52)
                                Image(systemName: "heart.fill")
                                    .font(.title3)
                                    .foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Favoritas")
                                    .font(.headline)
                                Text("\(favoriteTracks.count) canciones")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Tus playlists") {
                    if library.playlists.isEmpty {
                        Text("Crea una playlist con el botón + para organizar tu música.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 8)
                    } else {
                        ForEach(library.playlists) { playlist in
                            NavigationLink {
                                PlaylistDetailView(title: playlist.name, playlist: playlist, tracksOverride: nil)
                            } label: {
                                HStack(spacing: 14) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(LinearGradient(colors: [Color(hex: "6366F1"), Color(hex: "8B5CF6")], startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 52, height: 52)
                                        Image(systemName: "music.note.list")
                                            .font(.title3)
                                            .foregroundStyle(.white)
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(playlist.name)
                                            .font(.headline)
                                        Text("\(library.tracks(in: playlist).count) canciones")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    library.deletePlaylist(playlist)
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                Color.clear
                    .frame(height: 76)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .navigationTitle("Playlists")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        newPlaylistName = ""
                        showCreateAlert = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .alert("Nueva playlist", isPresented: $showCreateAlert) {
                TextField("Nombre de la playlist", text: $newPlaylistName)
                Button("Cancelar", role: .cancel) {}
                Button("Crear") {
                    library.createPlaylist(name: newPlaylistName)
                }
            }
        }
    }
}

struct PlaylistDetailView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    let title: String
    let playlist: Playlist?
    let tracksOverride: [Track]?
    @State private var showAddTracksSheet = false

    private var currentTracks: [Track] {
        if let override = tracksOverride { return override }
        guard let playlist = playlist,
              let live = library.playlists.first(where: { $0.id == playlist.id }) else {
            return []
        }
        return library.tracks(in: live)
    }

    var body: some View {
        List {
            if !currentTracks.isEmpty {
                Section {
                    HStack(spacing: 12) {
                        Button {
                            player.playAll(currentTracks, shuffled: false)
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
                            player.playAll(currentTracks, shuffled: true)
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
            }

            Section {
                if currentTracks.isEmpty {
                    Text("No hay canciones todavía.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(currentTracks) { track in
                        Button {
                            player.play(track: track, in: currentTracks)
                        } label: {
                            HStack(spacing: 12) {
                                TrackArtworkView(track: track, size: 46, cornerRadius: 8)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(track.title)
                                        .font(.body)
                                        .lineLimit(1)
                                    Text(track.artist)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                if track.duration > 0 {
                                    Text(formatTime(track.duration))
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing) {
                            if let playlist = playlist {
                                Button(role: .destructive) {
                                    library.removeTrack(track, from: playlist)
                                } label: {
                                    Label("Quitar", systemImage: "minus.circle")
                                }
                            }
                        }
                    }
                }
            }

            Color.clear
                .frame(height: 76)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .navigationTitle(title)
        .toolbar {
            if playlist != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddTracksSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $showAddTracksSheet) {
            if let playlist = playlist {
                PickTracksForPlaylistSheet(playlist: playlist)
                    .environmentObject(library)
            }
        }
    }
}

struct PickTracksForPlaylistSheet: View {
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) var dismiss
    let playlist: Playlist

    var body: some View {
        NavigationStack {
            List {
                ForEach(library.tracks) { track in
                    let livePlaylist = library.playlists.first(where: { $0.id == playlist.id }) ?? playlist
                    let included = livePlaylist.trackIDs.contains(track.id)
                    Button {
                        if included {
                            library.removeTrack(track, from: livePlaylist)
                        } else {
                            library.addTrack(track, to: livePlaylist)
                        }
                    } label: {
                        HStack {
                            TrackArtworkView(track: track, size: 40, cornerRadius: 7)
                            VStack(alignment: .leading) {
                                Text(track.title).lineLimit(1)
                                Text(track.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: included ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(included ? Color(hex: "FA2D48") : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("Añadir canciones")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
        }
    }
}
