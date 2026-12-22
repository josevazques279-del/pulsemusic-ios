import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @State private var scanMessage: String?

    private var formattedStorage: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: library.totalStorageBytes())
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Temporizador de apagado") {
                    if let remaining = player.sleepTimerRemaining {
                        HStack {
                            Label("Se detendrá en", systemImage: "moon.zzz.fill")
                                .foregroundStyle(Color(hex: "FA2D48"))
                            Spacer()
                            Text(formatTime(remaining))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Button("Cancelar temporizador", role: .destructive) {
                            player.setSleepTimer(minutes: nil)
                        }
                    } else {
                        ForEach([15, 30, 45, 60], id: \.self) { mins in
                            Button {
                                player.setSleepTimer(minutes: mins)
                            } label: {
                                HStack {
                                    Label("\(mins) minutos", systemImage: "timer")
                                        .foregroundStyle(.primary)
                                    Spacer()
                                }
                            }
                        }
                    }
                }

                Section("Velocidad de reproducción") {
                    Picker("Velocidad", selection: Binding(
                        get: { player.playbackRate },
                        set: { player.setPlaybackRate($0) }
                    )) {
                        Text("0.75x").tag(Float(0.75))
                        Text("1.0x (Normal)").tag(Float(1.0))
                        Text("1.25x").tag(Float(1.25))
                        Text("1.5x").tag(Float(1.5))
                    }
                    .pickerStyle(.segmented)
                }

                Section("Biblioteca y Archivos") {
                    HStack {
                        Label("Canciones locales", systemImage: "music.note")
                        Spacer()
                        Text("\(library.tracks.count)")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Label("Almacenamiento usado", systemImage: "internaldrive")
                        Spacer()
                        Text(formattedStorage)
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        Task {
                            await library.scanDocumentsMusicFolder()
                            scanMessage = "Carpeta sincronizada (\(library.tracks.count) canciones)."
                        }
                    } label: {
                        Label("Escanear carpeta PulseMusic en Archivos", systemImage: "arrow.clockwise")
                    }

                    if let msg = scanMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Acerca de PulseMusic") {
                    HStack {
                        Text("Versión")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    Text("Soporta audio en segundo plano, controles en pantalla de bloqueo, AirPlay, MP3, M4A, WAV, FLAC y radios en vivo.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Color.clear
                    .frame(height: 76)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .navigationTitle("Ajustes")
        }
    }
}
