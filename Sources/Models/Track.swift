import Foundation

struct Track: Identifiable, Hashable {
    enum Source: Hashable {
        case mediaLibrary(persistentID: UInt64)
        case file
    }

    let id: String
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval
    let url: URL
    let source: Source
    var trackNumber: Int = 0

    var durationText: String { Formatters.time(duration) }
}

struct AlbumGroup: Identifiable, Hashable {
    let id: String
    let title: String
    let artist: String
    let tracks: [Track]
}

struct ArtistGroup: Identifiable, Hashable {
    let id: String
    let name: String
    let tracks: [Track]
}

enum Formatters {
    static func time(_ t: TimeInterval) -> String {
        guard t.isFinite, t >= 0 else { return "0:00" }
        let total = Int(t.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

enum Grouping {
    static func byTitle(_ a: Track, _ b: Track) -> Bool {
        a.title.localizedCaseInsensitiveCompare(b.title) == .orderedAscending
    }

    static func byTrackNumber(_ a: Track, _ b: Track) -> Bool {
        if a.trackNumber != b.trackNumber { return a.trackNumber < b.trackNumber }
        return byTitle(a, b)
    }

    static func albums(from tracks: [Track]) -> [AlbumGroup] {
        Dictionary(grouping: tracks) { "\($0.album)|\($0.artist)" }
            .map { key, items in
                AlbumGroup(id: key,
                           title: items[0].album,
                           artist: items[0].artist,
                           tracks: items.sorted(by: byTrackNumber))
            }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    static func artists(from tracks: [Track]) -> [ArtistGroup] {
        Dictionary(grouping: tracks) { $0.artist }
            .map { name, items in
                ArtistGroup(id: name, name: name, tracks: items.sorted(by: byTitle))
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
