import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerManager

    enum LibraryTab: String, CaseIterable, Identifiable {
        case tracks = "Faixas"
        case albums = "Álbuns"
        case artists = "Artistas"
        var id: String { rawValue }
    }

    @State private var tab: LibraryTab = .tracks
    @State private var search = ""
    @State private var showNowPlaying = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TabStrip(selection: $tab)
                content
            }
            .navigationTitle("Música")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            openImporter()
                        } label: {
                            Label("Importar arquivos", systemImage: "square.and.arrow.down")
                        }
                        if library.mediaStatus == .notDetermined {
                            Button {
                                Task { await library.requestMediaAccess() }
                            } label: {
                                Label("Permitir acesso à biblioteca", systemImage: "music.note.list")
                            }
                        }
                        Button {
                            Task { await library.reload() }
                        } label: {
                            Label("Atualizar biblioteca", systemImage: "arrow.clockwise")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .searchable(text: $search, prompt: "Buscar músicas, álbuns, artistas")
            .safeAreaInset(edge: .bottom) {
                MiniPlayerView { showNowPlaying = true }
            }
        }
        .sheet(isPresented: $showNowPlaying) {
            NowPlayingView()
                .environmentObject(player)
                .presentationDragIndicator(.visible)
        }
        .alert(
            "Importação",
            isPresented: Binding(
                get: { library.importMessage != nil },
                set: { if !$0 { library.importMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(library.importMessage ?? "")
        }
    }

    private func openImporter() {
        AudioImporter.shared.present { urls in
            Task { await library.importFiles(urls) }
        }
    }

    @ViewBuilder
    private var content: some View {
        if library.tracks.isEmpty {
            EmptyLibraryView(onImport: openImporter)
        } else {
            let tracks = filteredTracks
            switch tab {
            case .tracks:
                TrackListView(tracks: tracks)
                    .refreshable { await library.reload() }
            case .albums:
                AlbumsGridView(albums: Grouping.albums(from: tracks))
            case .artists:
                ArtistsListView(artists: Grouping.artists(from: tracks))
            }
        }
    }

    private var filteredTracks: [Track] {
        let query = search.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return library.tracks }
        return library.tracks.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || $0.artist.localizedCaseInsensitiveContains(query)
                || $0.album.localizedCaseInsensitiveContains(query)
        }
    }
}

/// Abas em texto com um sublinhado que acompanha a aba escolhida.
struct TabStrip: View {
    @Binding var selection: ContentView.LibraryTab
    @Namespace private var underline

    var body: some View {
        HStack(spacing: 24) {
            ForEach(ContentView.LibraryTab.allCases) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selection = item }
                } label: {
                    VStack(spacing: 6) {
                        Text(item.rawValue)
                            .font(.system(size: 17, weight: selection == item ? .bold : .regular))
                            .foregroundStyle(selection == item ? Color.primary : Color.secondary)
                        ZStack {
                            Capsule().fill(Color.clear).frame(height: 3)
                            if selection == item {
                                Capsule()
                                    .fill(Color.accentColor)
                                    .frame(height: 3)
                                    .matchedGeometryEffect(id: "underline", in: underline)
                            }
                        }
                    }
                    .fixedSize()
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
    }
}
