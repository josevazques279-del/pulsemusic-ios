import SwiftUI

struct RadioView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager

    @State private var showAddSheet = false
    @State private var stationName = ""
    @State private var stationGenre = ""
    @State private var stationURL = ""

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(library.radioStations) { station in
                        let isPlayingThis = player.currentTrack?.id == station.id && player.isPlaying
                        Button {
                            let allRadioTracks = library.radioStations.map { $0.toTrack() }
                            player.play(track: station.toTrack(), in: allRadioTracks)
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Image(systemName: isPlayingThis ? "waveform" : "dot.radiowaves.left.and.right")
                                        .font(.title2.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Spacer()
                                    if isPlayingThis {
                                        Text("EN VIVO")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(.white.opacity(0.25), in: Capsule())
                                            .foregroundStyle(.white)
                                    }
                                }

                                Spacer(minLength: 18)

                                Text(station.name)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .lineLimit(1)

                                Text(station.genre)
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.8))
                                    .lineLimit(1)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, minHeight: 136, alignment: .leading)
                            .background(
                                LinearGradient(
                                    colors: [Color(hex: station.colorHex), Color(hex: station.colorHex).opacity(0.55)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(.white.opacity(isPlayingThis ? 0.55 : 0.12), lineWidth: isPlayingThis ? 2 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button(role: .destructive) {
                                library.deleteRadioStation(station)
                            } label: {
                                Label("Eliminar emisora", systemImage: "trash")
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 100)
            }
            .navigationTitle("Radio en vivo")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        stationName = ""
                        stationGenre = ""
                        stationURL = ""
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                NavigationStack {
                    Form {
                        Section("Detalles de la emisora") {
                            TextField("Nombre (ej. Lo-Fi Beats)", text: $stationName)
                            TextField("Género (ej. Chill)", text: $stationGenre)
                            TextField("URL del stream (https://...)", text: $stationURL)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                    }
                    .navigationTitle("Añadir stream")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancelar") { showAddSheet = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Guardar") {
                                library.addRadioStation(name: stationName, genre: stationGenre, url: stationURL)
                                showAddSheet = false
                            }
                            .disabled(stationName.trimmingCharacters(in: .whitespaces).isEmpty || URL(string: stationURL) == nil)
                        }
                    }
                }
            }
        }
    }
}
