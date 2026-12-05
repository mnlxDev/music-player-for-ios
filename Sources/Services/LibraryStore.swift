import Foundation
import AVFoundation
import MediaPlayer

/// Biblioteca de faixas. No iOS, um app não enxerga todos os arquivos do celular:
/// ele lê (1) a biblioteca do app Música e (2) os arquivos importados para a pasta do app.
@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var tracks: [Track] = []
    @Published private(set) var isLoading = false
    @Published private(set) var mediaStatus = MPMediaLibrary.authorizationStatus()
    /// Resultado da última importação, mostrado ao usuário em um alerta.
    @Published var importMessage: String?

    private static let supportedExtensions: Set<String> = [
        "mp3", "m4a", "aac", "wav", "aif", "aiff", "flac", "alac", "caf"
    ]

    private let documentsURL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]

    init() {
        Task { await reload() }
    }

    // MARK: - Permissão

    func requestMediaAccess() async {
        mediaStatus = await Self.requestMediaAuthorization()
        await reload()
    }

    nonisolated private static func requestMediaAuthorization() async -> MPMediaLibraryAuthorizationStatus {
        await withCheckedContinuation { continuation in
            MPMediaLibrary.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    // MARK: - Carregar

    func reload() async {
        isLoading = true
        defer { isLoading = false }

        mediaStatus = MPMediaLibrary.authorizationStatus()

        var all: [Track] = []
        if mediaStatus == .authorized {
            all += loadMediaLibrary()
        }
        all += await loadFolderFiles()
        tracks = all.sorted(by: Grouping.byTitle)
    }

    private func loadMediaLibrary() -> [Track] {
        let items = MPMediaQuery.songs().items ?? []
        return items.compactMap { item in
            // Faixas só na nuvem ou com DRM não têm assetURL e não podem ser tocadas aqui.
            guard let url = item.assetURL else { return nil }
            return Track(
                id: "ml-\(item.persistentID)",
                title: item.title ?? "Sem título",
                artist: item.artist ?? "Artista desconhecido",
                album: item.albumTitle ?? "Álbum desconhecido",
                duration: item.playbackDuration,
                url: url,
                source: .mediaLibrary(persistentID: item.persistentID),
                trackNumber: item.albumTrackNumber
            )
        }
    }

    private func loadFolderFiles() async -> [Track] {
        let fm = FileManager.default
        let root = documentsURL
        let subpaths = (try? fm.subpathsOfDirectory(atPath: root.path)) ?? []

        var result: [Track] = []
        for path in subpaths {
            let url = root.appendingPathComponent(path)
            guard Self.supportedExtensions.contains(url.pathExtension.lowercased()) else { continue }
            result.append(await Self.makeTrack(from: url, id: "file-\(path)"))
        }
        return result
    }

    nonisolated private static func makeTrack(from url: URL, id: String) async -> Track {
        let asset = AVURLAsset(url: url)

        var duration: TimeInterval = 0
        if let time = try? await asset.load(.duration), time.seconds.isFinite {
            duration = time.seconds
        }

        var title: String?
        var artist: String?
        var album: String?
        if let metadata = try? await asset.load(.commonMetadata) {
            title = await stringValue(in: metadata, for: .commonIdentifierTitle)
            artist = await stringValue(in: metadata, for: .commonIdentifierArtist)
            album = await stringValue(in: metadata, for: .commonIdentifierAlbumName)
        }

        let fallbackTitle = url.deletingPathExtension().lastPathComponent
        return Track(
            id: id,
            title: title ?? fallbackTitle,
            artist: artist ?? "Artista desconhecido",
            album: album ?? "Álbum desconhecido",
            duration: duration,
            url: url,
            source: .file
        )
    }

    nonisolated private static func stringValue(in items: [AVMetadataItem],
                                                for identifier: AVMetadataIdentifier) async -> String? {
        guard let item = AVMetadataItem.metadataItems(from: items, filteredByIdentifier: identifier).first else {
            return nil
        }
        return try? await item.load(.stringValue)
    }

    // MARK: - Importar arquivos

    func importFiles(_ urls: [URL]) async {
        let destination = documentsURL
        let allowed = Self.supportedExtensions

        let outcome = await Task.detached(priority: .userInitiated) { () -> (copied: Int, errors: [String]) in
            let fm = FileManager.default
            var copied = 0
            var errors: [String] = []

            for url in urls {
                let name = url.lastPathComponent
                guard allowed.contains(url.pathExtension.lowercased()) else {
                    errors.append("\(name): formato não suportado")
                    continue
                }

                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }

                let target = destination.appendingPathComponent(name)
                do {
                    if fm.fileExists(atPath: target.path) {
                        try fm.removeItem(at: target)
                    }
                    if accessed {
                        try fm.copyItem(at: url, to: target)
                    } else {
                        // Cópia temporária entregue pelo seletor: basta mover para a pasta do app.
                        try fm.moveItem(at: url, to: target)
                    }
                    copied += 1
                } catch {
                    errors.append("\(name): \(error.localizedDescription)")
                }
            }
            return (copied, errors)
        }.value

        await reload()

        var lines: [String] = []
        if outcome.copied > 0 {
            lines.append(outcome.copied == 1 ? "1 arquivo importado." : "\(outcome.copied) arquivos importados.")
        }
        if !outcome.errors.isEmpty {
            lines.append("Não importados:")
            lines.append(contentsOf: outcome.errors.prefix(5))
        }
        if lines.isEmpty { lines.append("Nenhum arquivo foi selecionado.") }
        importMessage = lines.joined(separator: "\n")
    }
}
