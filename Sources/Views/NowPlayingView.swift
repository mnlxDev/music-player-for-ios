import SwiftUI

/// Tela cheia do player: capa grande, barra de progresso e controles.
struct NowPlayingView: View {
    @EnvironmentObject private var player: PlayerManager
    @Environment(\.dismiss) private var dismiss

    @State private var isScrubbing = false
    @State private var scrubTime: Double = 0

    var body: some View {
        VStack(spacing: 0) {
            topBar

            Spacer(minLength: 12)

            ArtworkView(track: player.currentTrack, cornerRadius: 28)
                .shadow(color: .black.opacity(0.28), radius: 26, y: 14)
                .scaleEffect(player.isPlaying ? 1 : 0.9)
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: player.isPlaying)

            Spacer(minLength: 24)

            titleBlock
            progressBlock
                .padding(.top, 18)
            controls
                .padding(.top, 14)

            Spacer(minLength: 28)
        }
        .padding(.horizontal, 28)
        .background { backgroundView }
    }

    private var backgroundView: some View {
        ZStack {
            Color(.systemBackground)
            if let image = player.currentArtwork {
                Color.clear
                    .overlay {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .blur(radius: 70)
                    }
                    .clipped()
                    .opacity(0.55)
            }
        }
        .ignoresSafeArea()
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            Spacer()
            Text("Reproduzindo")
                .font(.system(size: 15, weight: .semibold))
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .foregroundStyle(.primary)
        .padding(.top, 14)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(player.currentTrack?.title ?? "")
                .font(.system(size: 24, weight: .bold))
                .lineLimit(1)
            Text(player.currentTrack?.artist ?? "")
                .font(.system(size: 17))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var progressBlock: some View {
        VStack(spacing: 4) {
            Slider(
                value: Binding(
                    get: { isScrubbing ? scrubTime : player.currentTime },
                    set: { scrubTime = $0 }
                ),
                in: 0...max(player.duration, 1),
                onEditingChanged: { editing in
                    if editing {
                        scrubTime = player.currentTime
                        isScrubbing = true
                    } else {
                        player.seek(to: scrubTime)
                        isScrubbing = false
                    }
                }
            )
            .tint(Color.accentColor)

            HStack {
                Text(Formatters.time(isScrubbing ? scrubTime : player.currentTime))
                Spacer()
                Text("-" + Formatters.time(max(player.duration - (isScrubbing ? scrubTime : player.currentTime), 0)))
            }
            .font(.system(size: 12))
            .monospacedDigit()
            .foregroundStyle(.secondary)
        }
    }

    private var controls: some View {
        HStack {
            Button {
                player.toggleShuffle()
            } label: {
                Image(systemName: "shuffle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(player.isShuffling ? Color.accentColor : Color.secondary)
                    .frame(width: 44, height: 44)
            }

            Spacer()

            Button {
                player.previous()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 30))
                    .frame(width: 56, height: 56)
            }

            Button {
                player.togglePlayPause()
            } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.white)
                    .frame(width: 76, height: 76)
                    .background(Color.accentColor, in: Circle())
            }

            Button {
                player.next()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 30))
                    .frame(width: 56, height: 56)
            }

            Spacer()

            Button {
                player.cycleRepeat()
            } label: {
                Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(player.repeatMode == .off ? Color.secondary : Color.accentColor)
                    .frame(width: 44, height: 44)
            }
        }
        .foregroundStyle(.primary)
    }
}
