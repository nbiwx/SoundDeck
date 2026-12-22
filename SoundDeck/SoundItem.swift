import Foundation

/// The outcome of turning a `SoundItem` back into a usable file URL.
struct SoundResolution {
    let url: URL
    let refreshedBookmark: Data?
    /// True when the URL's security scope must be opened before reading.
    let needsSecurityScope: Bool
}

/// A colour tag, stored as a stable name rather than a raw value so the palette can
/// be restyled without rewriting saved libraries.
enum SoundTint: String, Codable, CaseIterable, Identifiable {
    case none, amber, rose, violet, teal, lime

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "无"
        case .amber: return "琥珀"
        case .rose: return "玫红"
        case .violet: return "紫罗兰"
        case .teal: return "青绿"
        case .lime: return "青柠"
        }
    }
}

struct SoundItem: Identifiable, Codable, Equatable {
    let id: UUID
    /// Display name. Defaults to the file name but is renamable.
    var name: String
    /// On-disk file name. A rename does not change it, so bundled sounds keep resolving.
    var fileName: String
    var bookmarkData: Data?
    let isBundled: Bool
    /// Whether `bookmarkData` was created with `.withSecurityScope`. A bookmark must
    /// be resolved with the same option it was created with.
    var isSecurityScoped: Bool

    // MARK: Per-sound settings
    var volume: Float
    var loops: Bool
    /// Trim window, in seconds. `trimEnd == nil` means "play to the end".
    var trimStart: Double
    var trimEnd: Double?
    var tint: SoundTint
    /// True once the colour has been chosen — including deliberately choosing "无".
    /// Lets a fresh or legacy pad get a palette colour once, without overriding the choice later.
    var tintChosen: Bool
    var emoji: String?
    /// Single character used as this sound's keyboard trigger.
    var hotKey: String?

    // For bundled
    init(name: String) {
        self.init(name: name, isBundled: true)
    }

    // For imported
    init(name: String, bookmarkData: Data, isSecurityScoped: Bool) {
        self.init(name: name, isBundled: false)
        self.bookmarkData = bookmarkData
        self.isSecurityScoped = isSecurityScoped
    }

    private init(name: String, isBundled: Bool) {
        self.id = UUID()
        self.name = name
        self.fileName = name
        self.bookmarkData = nil
        self.isBundled = isBundled
        self.isSecurityScoped = false
        self.volume = 1
        self.loops = false
        self.trimStart = 0
        self.trimEnd = nil
        self.tint = .none
        self.tintChosen = false
        self.emoji = nil
        self.hotKey = nil
    }

    // Every added field is decoded leniently. Libraries written by earlier builds must
    // keep loading. A strict decoder deletes the whole deck of the user.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        fileName = try c.decodeIfPresent(String.self, forKey: .fileName) ?? name
        bookmarkData = try c.decodeIfPresent(Data.self, forKey: .bookmarkData)
        isBundled = try c.decode(Bool.self, forKey: .isBundled)
        isSecurityScoped = try c.decodeIfPresent(Bool.self, forKey: .isSecurityScoped) ?? false
        volume = try c.decodeIfPresent(Float.self, forKey: .volume) ?? 1
        loops = try c.decodeIfPresent(Bool.self, forKey: .loops) ?? false
        trimStart = try c.decodeIfPresent(Double.self, forKey: .trimStart) ?? 0
        trimEnd = try c.decodeIfPresent(Double.self, forKey: .trimEnd)
        tint = try c.decodeIfPresent(SoundTint.self, forKey: .tint) ?? .none
        // Libraries written before this flag existed: treat a non-"none" tint as chosen.
        tintChosen = try c.decodeIfPresent(Bool.self, forKey: .tintChosen) ?? (tint != .none)
        emoji = try c.decodeIfPresent(String.self, forKey: .emoji)
        hotKey = try c.decodeIfPresent(String.self, forKey: .hotKey)
    }

    /// Initial for the button badge when no emoji is set.
    var initials: String {
        let letters = name.drop { !$0.isLetter && !$0.isNumber }
        return letters.isEmpty ? "♪" : String(letters.prefix(1)).uppercased()
    }

    func resolve() -> SoundResolution? {
        if isBundled {
            guard let resourceURL = Bundle.main.resourceURL else { return nil }
            return SoundResolution(
                url: resourceURL.appendingPathComponent(fileName),
                refreshedBookmark: nil,
                needsSecurityScope: false
            )
        }
        guard let bookmarkData else { return nil }
        let options: URL.BookmarkResolutionOptions = isSecurityScoped ? [.withSecurityScope] : []
        var isStale = false
        do {
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: options,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            guard isStale else {
                return SoundResolution(url: url, refreshedBookmark: nil, needsSecurityScope: isSecurityScoped)
            }
            print("[DEBUG] Bookmark for \(name) is stale; refreshing")
            let didAccess = isSecurityScoped && url.startAccessingSecurityScopedResource()
            defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
            let refreshed = try? BookmarkFlavor.makeBookmark(for: url, scoped: isSecurityScoped)
            return SoundResolution(url: url, refreshedBookmark: refreshed, needsSecurityScope: isSecurityScoped)
        } catch {
            print("[DEBUG] Failed to resolve bookmark for \(name): \(error)")
            return nil
        }
    }
}

/// Chooses between security-scoped and plain bookmarks at runtime.
///
/// Security-scoped bookmarks are the right tool for a sandboxed app, but creating one
/// binds it to the app's code-signing identity. An ad-hoc signed build (no Developer
/// Team ID) has no stable identity to bind to, and creation fails with
/// NSCocoaErrorDomain 256 even when the file is perfectly readable. Try the scoped
/// form first and fall back to a plain bookmark, which is sufficient unsandboxed.
enum BookmarkFlavor {
    struct Result {
        let data: Data
        let isSecurityScoped: Bool
    }

    static func makeBookmark(for url: URL, scoped: Bool) throws -> Data {
        try url.bookmarkData(
            options: scoped ? [.withSecurityScope] : [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
    }

    static func create(for url: URL) throws -> Result {
        do {
            return Result(data: try makeBookmark(for: url, scoped: true), isSecurityScoped: true)
        } catch {
            let ns = error as NSError
            print("[DEBUG] Security-scoped bookmark unavailable (\(ns.domain) \(ns.code)); using a plain bookmark")
            return Result(data: try makeBookmark(for: url, scoped: false), isSecurityScoped: false)
        }
    }
}
