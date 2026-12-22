import SwiftUI
import AVKit

struct NowPlayingView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @Environment(\.dismiss) var dismiss

    @State private var isDraggingSlider = false
    @State private var dragTime: TimeInterval = 0
    @State private var showQueue = false
    @State private var showLyrics = false
    @State private var showYouTubeSheet = false
    @State private var lyricsText: String = ""
    @State private var isLoadingLyrics = false

    var body: some View {
        ZStack {
            if let track = player.currentTrack, let url = track.remoteArtworkURL {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                            .blur(radius: 75)
                            .overlay(Color.black.opacity(0.62))
                    } else {
                        defaultBackdrop
                    }
                }
                .ignoresSafeArea()
            } else {
                defaultBackdrop
            }

            if let track = player.currentTrack {
                VStack(spacing: 18) {
                    Capsule()
                        .fill(Color.white.opacity(0.32))
                        .frame(width: 40, height: 5)
                        .padding(.top, 10)

                    if showLyrics {
                        // Apple Music Live Lyrics Overlay
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 12) {
                                TrackArtworkView(track: track, size: 48, cornerRadius: 8)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(track.title)
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    HStack(spacing: 4) {
                                        if track.isVerifiedArtist { VerifiedBadge(size: 11) }
                                        Text(track.artist)
                                            .font(.subheadline)
                                            .foregroundStyle(.white.opacity(0.75))
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 24)

                            ScrollView {
                                if isLoadingLyrics {
                                    ProgressView("Buscando letra...")
                                        .tint(.white)
                                        .padding(.top, 60)
                                        .frame(maxWidth: .infinity)
                                } else {
                                    Text(lyricsText)
                                        .font(.title3.weight(.bold))
                                        .lineSpacing(8)
                                        .foregroundStyle(.white.opacity(0.92))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, 24)
                                        .padding(.vertical, 12)
                                }
                            }
                        }
                        .frame(maxHeight: .infinity)
                    } else {
                        Spacer(minLength: 4)

                        TrackArtworkView(track: track, size: 295, cornerRadius: 16)
                            .shadow(color: .black.opacity(0.55), radius: 28, y: 16)
                            .scaleEffect(player.isPlaying ? 1.0 : 0.88)
                            .animation(.spring(response: 0.45, dampingFraction: 0.72), value: player.isPlaying)

                        HStack(alignment: .center, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(track.title)
                                    .font(.title2.bold())
                                    .foregroundStyle(.white)
                                    .lineLimit(1)

                                HStack(spacing: 5) {
                                    if track.isVerifiedArtist {
                                        Image(systemName: "checkmark.seal.fill")
                                            .font(.caption)
                                            .foregroundStyle(Color.appleMusicRed)
                                    }
                                    Text(track.isStream ? "EN VIVO • \(track.artist)" : track.artist)
                                        .font(.body)
                                        .foregroundStyle(.white.opacity(0.75))
                                        .lineLimit(1)
                                }
                            }

                            Spacer()

                            if !track.isStream {
                                let isFav = library.isFavorite(track)
                                Button {
                                    library.toggleFavorite(track)
                                } label: {
                                    Image(systemName: isFav ? "star.fill" : "star")
                                        .font(.title3)
                                        .foregroundStyle(isFav ? Color.appleMusicRed : .white.opacity(0.85))
                                        .frame(width: 34, height: 34)
                                        .background(Color.white.opacity(0.14), in: Circle())
                                }
                            }
                        }
                        .padding(.horizontal, 28)
                    }

                    // Lossless / Audio badge + Full Song on YouTube button
                    HStack(spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "waveform.badge.mic")
                                .font(.caption2)
                            Text(track.isStream ? "RADIO HD EN VIVO" : player.selectedEQPreset.uppercased())
                                .font(.system(size: 10, weight: .bold))
                                .tracking(0.8)
                        }
                        .foregroundStyle(.white.opacity(0.65))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.1), in: Capsule())

                        if !track.isStream && track.fileName == nil {
                            Button {
                                player.pause()
                                showYouTubeSheet = true
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "play.rectangle.fill")
                                        .font(.caption)
                                    Text("Completa en YouTube")
                                        .font(.system(size: 11, weight: .bold))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Color.appleMusicRed, in: Capsule())
                            }
                        }
                    }

                    // Scrubber
                    if !track.isStream {
                        VStack(spacing: 6) {
                            Slider(
                                value: Binding(
                                    get: { isDraggingSlider ? dragTime : player.currentTime },
                                    set: { newValue in
                                        dragTime = newValue
                                        isDraggingSlider = true
                                    }
                                ),
                                in: 0...max(player.duration, 1),
                                onEditingChanged: { editing in
                                    if !editing {
                                        player.seek(to: dragTime)
                                        isDraggingSlider = false
                                    }
                                }
                            )
                            .tint(.white)

                            HStack {
                                Text(formatTime(isDraggingSlider ? dragTime : player.currentTime))
                                Spacer()
                                Text("-\(formatTime(max(0, player.duration - (isDraggingSlider ? dragTime : player.currentTime))))")
                            }
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.7))
                        }
                        .padding(.horizontal, 28)
                    }

                    // Transport Controls
                    HStack(spacing: 34) {
                        Button {
                            player.toggleShuffle()
                        } label: {
                            Image(systemName: "shuffle")
                                .font(.title3)
                                .foregroundStyle(player.isShuffleEnabled ? Color.appleMusicRed : .white.opacity(0.65))
                        }

                        Button {
                            player.previousTrack()
                        } label: {
                            Image(systemName: "backward.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(.white)
                        }

                        Button {
                            player.togglePlayPause()
                        } label: {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 46))
                                .foregroundStyle(.white)
                                .frame(width: 60, height: 60)
                        }

                        Button {
                            player.nextTrack()
                        } label: {
                            Image(systemName: "forward.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(.white)
                        }

                        Button {
                            player.cycleRepeatMode()
                        } label: {
                            Image(systemName: player.repeatMode.iconName)
                                .font(.title3)
                                .foregroundStyle(player.repeatMode == .off ? .white.opacity(0.65) : Color.appleMusicRed)
                        }
                    }

                    // Bottom Apple Music Utility Bar (Lyrics + AirPlay + EQ + Queue)
                    HStack {
                        Button {
                            withAnimation { showLyrics.toggle() }
                            if showLyrics {
                                Task { await fetchLyrics(for: track) }
                            }
                        } label: {
                            Image(systemName: showLyrics ? "quote.bubble.fill" : "quote.bubble")
                                .font(.title3)
                                .foregroundStyle(showLyrics ? Color.appleMusicRed : .white.opacity(0.85))
                                .frame(width: 36, height: 36)
                        }

                        Spacer()

                        AirPlayRoutePicker()
                            .frame(width: 36, height: 36)

                        Spacer()

                        Menu {
                            ForEach(AudioPlayerManager.eqPresets, id: \.self) { preset in
                                Button {
                                    player.selectedEQPreset = preset
                                } label: {
                                    HStack {
                                        Text(preset)
                                        if player.selectedEQPreset == preset {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        } label: {
                            Image(systemName: "slider.vertical.3")
                                .font(.title3)
                                .foregroundStyle(.white.opacity(0.85))
                                .frame(width: 36, height: 36)
                        }

                        Spacer()

                        Button {
                            showQueue = true
                        } label: {
                            Image(systemName: "list.bullet")
                                .font(.title3)
                                .foregroundStyle(.white.opacity(0.85))
                                .frame(width: 36, height: 36)
                        }
                    }
                    .padding(.horizontal, 34)
                    .padding(.bottom, 16)
                }
            }
        }
        .sheet(isPresented: $showQueue) {
            NavigationStack {
                List {
                    Section("A continuación") {
                        ForEach(player.queue) { item in
                            Button {
                                player.play(track: item, in: player.queue)
                                showQueue = false
                            } label: {
                                HStack(spacing: 12) {
                                    TrackArtworkView(track: item, size: 42, cornerRadius: 7)
                                    VStack(alignment: .leading) {
                                        Text(item.title)
                                            .foregroundStyle(player.currentTrack?.id == item.id ? Color.appleMusicRed : .primary)
                                            .lineLimit(1)
                                        Text(item.artist)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .navigationTitle("Cola de reproducción")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Listo") { showQueue = false }
                    }
                }
            }
        }
        .sheet(isPresented: $showYouTubeSheet) {
            if let track = player.currentTrack {
                YouTubeFullPlayerSheet(track: track)
            }
        }
    }

    private func fetchLyrics(for track: Track) async {
        guard !track.isStream else {
            lyricsText = "Transmisión de radio en vivo."
            return
        }
        isLoadingLyrics = true
        defer { isLoadingLyrics = false }

        let artistEnc = track.artist.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
        let titleEnc = track.title.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
        guard let url = URL(string: "https://api.lyrics.ovh/v1/\(artistEnc)/\(titleEnc)") else {
            lyricsText = "Letra no disponible para esta canción."
            return
        }

        struct LyricsResp: Decodable { let lyrics: String? }
        if let (data, _) = try? await URLSession.shared.data(from: url),
           let decoded = try? JSONDecoder().decode(LyricsResp.self, from: data),
           let text = decoded.lyrics, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lyricsText = text
        } else {
            lyricsText = "Letra no disponible por el momento para \"\(track.title)\" de \(track.artist)."
        }
    }

    private var defaultBackdrop: some View {
        LinearGradient(
            colors: [Color(hex: "2B0E17"), Color(hex: "0A0A0E")],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

struct AirPlayRoutePicker: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.tintColor = .white
        picker.activeTintColor = UIColor(Color.appleMusicRed)
        picker.prioritizesVideoDevices = false
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}
