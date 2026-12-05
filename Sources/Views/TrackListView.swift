import SwiftUI

/// Lista de faixas com os botões "Reproduzir" e "Aleatório" no topo.
struct TrackListView: View {
    @EnvironmentObject private var player: PlayerManager
    let tracks: [Track]

    var body: some View {
        List {
            header
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))

            ForEach(tracks) { track in
                Button {
                    player.start(track, in: tracks)
                } label: {
                    TrackRow(
                        track: track,
                        isCurrent: player.currentTrack?.id == track.id,
                        isPlaying: player.isPlaying
                    )
                }
                .buttonStyle(.plain)
                .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
            }
        }
        .listStyle(.plain)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(tracks.count == 1 ? "1 faixa" : "\(tracks.count) faixas")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)

            Spacer()

            pill("Reproduzir", icon: "play.fill") {
                player.playAll(tracks, shuffled: false)
            }
            pill("Aleatório", icon: "shuffle") {
                player.playAll(tracks, shuffled: true)
            }
        }
    }

    private func pill(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.accentColor.opacity(0.14), in: Capsule())
                .foregroundStyle(Color.accentColor)
        }
        .buttonStyle(.plain)
    }
}

/// Tela que mostra as faixas de um álbum ou de um artista.
struct TrackCollectionView: View {
    let title: String
    let tracks: [Track]

    var body: some View {
        TrackListView(tracks: tracks)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
    }
}
