import SwiftUI

/// Barra de reprodução fixa na parte de baixo da biblioteca.
struct MiniPlayerView: View {
    @EnvironmentObject private var player: PlayerManager
    var onTap: () -> Void

    var body: some View {
        if let track = player.currentTrack {
            VStack(spacing: 6) {
                HStack(spacing: 12) {
                    ArtworkView(track: track, cornerRadius: 8)
                        .frame(width: 44, height: 44)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title)
                            .font(.system(size: 15, weight: .semibold))
                            .lineLimit(1)
                        Text(track.artist)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    Button {
                        player.previous()
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 20))
                            .frame(width: 40, height: 40)
                    }
                    Button {
                        player.togglePlayPause()
                    } label: {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 22))
                            .frame(width: 40, height: 40)
                    }
                    Button {
                        player.next()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 20))
                            .frame(width: 40, height: 40)
                    }
                }
                .foregroundStyle(.primary)

                ProgressView(
                    value: min(player.currentTime, max(player.duration, 1)),
                    total: max(player.duration, 1)
                )
                .tint(Color.accentColor)
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 10)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(.horizontal, 12)
            .padding(.bottom, 6)
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
        }
    }
}
