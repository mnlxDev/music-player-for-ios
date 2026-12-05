import SwiftUI

struct AlbumsGridView: View {
    let albums: [AlbumGroup]

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 22) {
                ForEach(albums) { album in
                    NavigationLink {
                        TrackCollectionView(title: album.title, tracks: album.tracks)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            ArtworkView(track: album.tracks.first, cornerRadius: 14)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(album.title)
                                    .font(.system(size: 15, weight: .semibold))
                                    .lineLimit(1)
                                Text(album.artist)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
    }
}

struct ArtistsListView: View {
    let artists: [ArtistGroup]

    var body: some View {
        List(artists) { artist in
            NavigationLink {
                TrackCollectionView(title: artist.name, tracks: artist.tracks)
            } label: {
                HStack(spacing: 14) {
                    ArtworkView(track: artist.tracks.first, cornerRadius: 26)
                        .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(artist.name)
                            .font(.system(size: 16))
                            .lineLimit(1)
                        Text(artist.tracks.count == 1 ? "1 faixa" : "\(artist.tracks.count) faixas")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.plain)
    }
}
