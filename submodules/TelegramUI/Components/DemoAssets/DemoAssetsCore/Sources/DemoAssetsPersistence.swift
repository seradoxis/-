import Foundation

public protocol DemoAssetsPersistence: AnyObject {
    func load() -> DemoAssetsState?
    func save(_ state: DemoAssetsState) throws
    /// Folder for user-picked NFT pictures, or nil when pictures are not supported (tests).
    var imagesDirectory: URL? { get }
    func removeAll()
}

/// Keeps demo data in its own folder, outside Telegram's Postbox database and media cache:
/// `Application Support/DemoAssets/account-<id>/state.json` plus `images/`.
/// The folder is excluded from iCloud/iTunes backup, so demo data never leaves the device.
public final class DemoAssetsFilePersistence: DemoAssetsPersistence {
    public let directory: URL
    private let stateURL: URL
    public let imagesDirectory: URL?

    public init(rootDirectory: URL, accountKey: String) {
        let safeKey = accountKey.filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        self.directory = rootDirectory.appendingPathComponent("DemoAssets", isDirectory: true).appendingPathComponent("account-\(safeKey.isEmpty ? "default" : safeKey)", isDirectory: true)
        self.stateURL = self.directory.appendingPathComponent("state.json")
        self.imagesDirectory = self.directory.appendingPathComponent("images", isDirectory: true)
        self.ensureDirectories()
    }

    /// The default root: the app's own Application Support folder (not the shared app group, so extensions,
    /// widgets and the notification service never see demo data).
    public static func defaultRootDirectory() -> URL {
        let urls = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        return urls.first ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
    }

    private func ensureDirectories() {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: self.directory, withIntermediateDirectories: true, attributes: nil)
        if let imagesDirectory = self.imagesDirectory {
            try? fileManager.createDirectory(at: imagesDirectory, withIntermediateDirectories: true, attributes: nil)
        }
        #if os(iOS)
        var url = self.directory.deletingLastPathComponent()
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
        #endif
    }

    public func load() -> DemoAssetsState? {
        guard let data = try? Data(contentsOf: self.stateURL) else {
            return nil
        }
        do {
            return try DemoAssetsCoding.decode(data)
        } catch {
            // Keep the unreadable file for inspection and start over, rather than crash or lose it silently.
            let backup = self.directory.appendingPathComponent("state-unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: self.stateURL, to: backup)
            return nil
        }
    }

    public func save(_ state: DemoAssetsState) throws {
        self.ensureDirectories()
        let data = try DemoAssetsCoding.encode(state)
        try data.write(to: self.stateURL, options: [.atomic])
    }

    public func removeAll() {
        try? FileManager.default.removeItem(at: self.directory)
        self.ensureDirectories()
    }
}

public final class DemoAssetsMemoryPersistence: DemoAssetsPersistence {
    public private(set) var stored: Data?
    public private(set) var saveCount = 0
    public let imagesDirectory: URL? = nil

    public init() {
    }

    public func load() -> DemoAssetsState? {
        guard let stored = self.stored else {
            return nil
        }
        return try? DemoAssetsCoding.decode(stored)
    }

    public func save(_ state: DemoAssetsState) throws {
        self.stored = try DemoAssetsCoding.encode(state)
        self.saveCount += 1
    }

    public func removeAll() {
        self.stored = nil
    }
}

public enum DemoAssetsCoding {
    public static func encode(_ state: DemoAssetsState) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(state)
    }

    public static func decode(_ data: Data) throws -> DemoAssetsState {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        var state = try decoder.decode(DemoAssetsState.self, from: data)
        if state.version < DemoAssetsState.currentVersion {
            state.version = DemoAssetsState.currentVersion
        }
        return state
    }
}
