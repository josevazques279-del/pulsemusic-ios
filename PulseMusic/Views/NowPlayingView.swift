import SwiftUI
import AVKit

struct NowPlayingView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @Environment(\.dismiss) var dismiss

    @State private var isDraggingSlider = false
    @State private var dragTime: TimeInterval = 0

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "1C1124"), Color(hex: "0A0A0E")],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if let track = player.currentTrack {
                VStack(spacing: 24) {
                    Capsule()
                        .fill(Color.white.opacity(0.28))
                        .frame(width: 42, height: 5)
                        .padding(.top, 12)

                    Spacer(minLength: 4)

                    // Album Art
                    TrackArtworkView(track: track, size: 300, cornerRadius: 24)
                        .shadow(color: Color(hex: "FA2D48").opacity(0.32), radius: 30, y: 14)
                        .scaleEffect(player.isPlaying ? 1.0 : 0.94)
                        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: player.isPlaying)

                    // Track info + Favorite
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(track.title)
                                .font(.title2.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(track.isStream ? "EN VIVO • \(track.artist)" : "\(track.artist) — \(track.album)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        if !track.isStream {
                            let isFav = library.tracks.first(where: { $0.id == track.id })?.isFavorite ?? track.isFavorite
                            Button {
                                library.toggleFavorite(track)
                            } label: {
                                Image(systemName: isFav ? "heart.fill" : "heart")
                                    .font(.title2)
                                    .foregroundStyle(isFav ? Color(hex: "FA2D48") : .white.opacity(0.75))
                            }
                        }
                    }
                    .padding(.horizontal, 28)

                    // Scrubber or Live badge
                    if track.isStream {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(Color(hex: "FA2D48"))
                                .frame(width: 8, height: 8)
                            Text("TRANSMISIÓN EN VIVO")
                                .font(.caption.bold())
                                .tracking(1.2)
                                .foregroundStyle(.secondary)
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
                            .tint(Color(hex: "FA2D48"))

                            HStack {
                                Text(formatTime(isDraggingSlider ? dragTime : player.currentTime))
                                Spacer()
                                Text(formatTime(player.duration))
                            }
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 28)
                    }

                    // Transport controls
                    HStack(spacing: 30) {
                        Button {
                            player.toggleShuffle()
                        } label: {
                            Image(systemName: "shuffle")
                                .font(.title3)
                                .foregroundStyle(player.isShuffleEnabled ? Color(hex: "FA2D48") : .white.opacity(0.65))
                        }

                        Button {
                            player.previousTrack()
                        } label: {
                            Image(systemName: "backward.fill")
                                .font(.title)
                                .foregroundStyle(.white)
                        }

                        Button {
                            player.togglePlayPause()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(.white)
                                    .frame(width: 68, height: 68)
                                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.title.bold())
                                    .foregroundStyle(.black)
                                    .offset(x: player.isPlaying ? 0 : 2)
                            }
                        }

                        Button {
                            player.nextTrack()
                        } label: {
                            Image(systemName: "forward.fill")
                                .font(.title)
                                .foregroundStyle(.white)
                        }

                        Button {
                            player.cycleRepeatMode()
                        } label: {
                            Image(systemName: player.repeatMode.iconName)
                                .font(.title3)
                                .foregroundStyle(player.repeatMode == .off ? .white.opacity(0.65) : Color(hex: "FA2D48"))
                        }
                    }

                    // Bottom utilities (AirPlay + Playback Rate + Sleep Timer indicator)
                    HStack {
                        AirPlayRoutePicker()
                            .frame(width: 36, height: 36)

                        Spacer()

                        if let remaining = player.sleepTimerRemaining {
                            Label(formatTime(remaining), systemImage: "moon.zzz.fill")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(Color(hex: "FA2D48"))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.white.opacity(0.1), in: Capsule())
                        }

                        Spacer()

                        if !track.isStream {
                            Menu {
                                ForEach([0.75, 1.0, 1.25, 1.5], id: \.self) { rate in
                                    Button("\(String(format: "%.2gx", rate))") {
                                        player.setPlaybackRate(Float(rate))
                                    }
                                }
                            } label: {
                                Text("\(String(format: "%.2gx", player.playbackRate))")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white.opacity(0.85))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.white.opacity(0.12), in: Capsule())
                            }
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.bottom, 20)

                    Spacer(minLength: 4)
                }
            } else {
                Text("Nada en reproducción")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct AirPlayRoutePicker: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.tintColor = .white
        picker.activeTintColor = UIColor(Color(hex: "FA2D48"))
        picker.prioritizesVideoDevices = false
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}
