import Foundation

/// Keeps Finder's monitored roots in sync with the lifetime of mounted volumes.
/// Call this model on the same queue as the Finder Sync controller.
final class MountedVolumeMonitor {
    private static let root = URL(fileURLWithPath: "/", isDirectory: true)

    private let mountedVolumes: () -> [URL]?
    private let updateDirectories: (Set<URL>) -> Void
    private var knownDirectories: Set<URL> = [MountedVolumeMonitor.root]
    private var lastApplied: Set<URL>?

    init(mountedVolumes: @escaping () -> [URL]?,
         updateDirectories: @escaping (Set<URL>) -> Void) {
        self.mountedVolumes = mountedVolumes
        self.updateDirectories = updateDirectories
    }

    func refresh() {
        reconcile()
    }

    func didMount(_ volume: URL) {
        let volume = normalize(volume)
        var withoutVolume = knownDirectories
        withoutVolume.remove(volume)
        withoutVolume.insert(Self.root)

        // A path may be unchanged after reconnecting even though the old
        // filesystem registration is no longer valid. Explicitly drop it first.
        apply(withoutVolume, force: true)
        reconcile(including: volume)
    }

    func didUnmount(_ volume: URL) {
        // A mount-table snapshot can lag behind this notification.
        reconcile(excluding: normalize(volume))
    }

    func didWake() {
        // Rebind existing paths too: device changes can happen during sleep.
        // Keep knownDirectories intact if the next enumeration fails.
        apply([Self.root], force: true)
        reconcile()
    }

    private func reconcile(including includedVolume: URL? = nil,
                           excluding excludedVolume: URL? = nil) {
        var directories = mountedVolumes().map { Set($0.map(normalize)) } ?? knownDirectories
        if let volume = includedVolume {
            directories.insert(volume)
        }
        if let volume = excludedVolume {
            directories.remove(volume)
        }
        directories.insert(Self.root)
        knownDirectories = directories
        apply(directories)
    }

    private func apply(_ directories: Set<URL>, force: Bool = false) {
        guard force || lastApplied != directories else { return }
        lastApplied = directories
        updateDirectories(directories)
    }

    private func normalize(_ url: URL) -> URL {
        return URL(fileURLWithPath: url.path, isDirectory: true).standardizedFileURL
    }
}
