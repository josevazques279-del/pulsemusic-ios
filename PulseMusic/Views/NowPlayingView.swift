import SwiftUI
import AVKit

struct NowPlayingView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @Environment(\.dismiss) var dismiss

    @State private var isDraggingSlider = false
    @State private var dragTime: TimeInterval = 0
    @State private var showQueue = false

    var body: some View {
        ZStack {
            // Dynamic blurred Apple Music background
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
                VStack(spacing: 22) {
                    Capsule()
                        .fill(Color.white.opacity(0.32))
                        .frame(width: 40, height: 5)
                        .padding(.top, 10)

                    Spacer(minLength: 4)

                    // Big Apple Music Artwork
                    TrackArtworkView(track: track, size: 305, cornerRadius: 16)
                        .shadow(color: .black.opacity(0.55), radius: 28, y: 16)
                        .scaleEffect(player.isPlaying ? 1.0 : 0.88)
                        .animation(.spring(response: 0.45, dampingFraction: 0.72), value: player.isPlaying)

                    // Title + Verified Artist + Favorite/Add buttons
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

                    // Scrubber or Live badge
                    if track.isStream {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(Color.appleMusicRed)
                                .frame(width: 8, height: 8)
                            Text("RADIO EN VIVO")
                                .font(.caption.bold())
                                .tracking(1.4)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .padding(.vertical, 10)
                    } else {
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
                                if track.isRemotePreview {
                                    Text("VISTA PREVIA OFICIAL")
                                        .font(.system(size: 10, weight: .bold))
                                        .tracking(0.8)
                                        .foregroundStyle(.white.opacity(0.55))
                                    Spacer()
                                }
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

                    // Bottom Apple Music Utility Row (AirPlay + Up Next Queue)
                    HStack {
                        AirPlayRoutePicker()
                            .frame(width: 36, height: 36)

                        Spacer()

                        if let remaining = player.sleepTimerRemaining {
                            Label(formatTime(remaining), systemImage: "moon.zzz.fill")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.white.opacity(0.16), in: Capsule())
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
                    .padding(.horizontal, 36)
                    .padding(.bottom, 18)

                    Spacer(minLength: 4)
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
