import Foundation

final class Fixture {
    var mounted: [URL]?
    private var updates = [Set<URL>]()
    lazy var monitor = MountedVolumeMonitor(
        mountedVolumes: { [unowned self] in self.mounted },
        updateDirectories: { [unowned self] in self.updates.append($0) })

    init(_ paths: [String]?) {
        mounted = paths?.map { URL(fileURLWithPath: $0, isDirectory: true) }
    }

    func expect(_ paths: [[String]], _ message: String) {
        let expected = paths.map { Set($0.map { URL(fileURLWithPath: $0, isDirectory: true) }) }
        guard updates == expected else {
            let actualPaths = updates.map { $0.map { $0.absoluteString }.sorted() }
            fatalError("\(message): got \(actualPaths), expected \(paths)")
        }
        updates.removeAll()
    }
}

let root = "/"
let t9 = "/Volumes/T9"
let archive = "/Volumes/Archive"

// Existing volumes must be registered at startup; ordinary unchanged snapshots
// must not disturb Finder's registrations.
do {
    let fixture = Fixture([root, t9, archive, t9])
    fixture.monitor.refresh()
    fixture.expect([[root, t9, archive]], "startup lost a preexisting volume")
    fixture.monitor.refresh()
    fixture.expect([], "unchanged refresh unnecessarily rebound volumes")

    fixture.mounted = [root, archive].map { URL(fileURLWithPath: $0, isDirectory: true) }
    fixture.monitor.refresh()
    fixture.expect([[root, archive]], "refresh kept a detached volume")
}

// The mount notification may arrive before enumeration notices the new volume.
// The explicit drop must still be sent when the volume was not previously known.
do {
    let fixture = Fixture([root])
    fixture.monitor.refresh()
    fixture.expect([[root]], "initial root was never registered")
    fixture.monitor.didMount(URL(fileURLWithPath: t9))
    fixture.expect([[root], [root, t9]], "late mount-table update hid a new volume")

    fixture.mounted = [root, t9].map { URL(fileURLWithPath: $0, isDirectory: true) }
    fixture.monitor.refresh()
    fixture.expect([], "catch-up snapshot unnecessarily rebound the volume")
}

// Reusing the same mount path must produce a drop and a fresh registration,
// including when no unmount notification was delivered.
do {
    let fixture = Fixture([root, t9, archive])
    fixture.monitor.refresh()
    fixture.expect([[root, t9, archive]], "remount fixture did not initialize")
    fixture.monitor.didMount(URL(fileURLWithPath: t9))
    fixture.expect([[root, archive], [root, t9, archive]],
                   "same-path mount did not renew the filesystem registration")

    // Even a stale snapshot still listing T9 must not override its unmount.
    fixture.monitor.didUnmount(URL(fileURLWithPath: t9))
    fixture.expect([[root, archive]], "stale enumeration overrode an unmount")
    fixture.monitor.didMount(URL(fileURLWithPath: t9))
    fixture.expect([[root, archive], [root, t9, archive]],
                   "reattach after unmount did not renew the same path")
}

// Notifications and snapshots can spell the same directory differently.
do {
    let fixture = Fixture([root])
    fixture.monitor.refresh()
    fixture.expect([[root]], "normalization fixture did not initialize")
    fixture.monitor.didMount(URL(string: "file:///Volumes/Work%20Disk/../Work%20Disk")!)
    fixture.expect([[root], [root, "/Volumes/Work Disk"]],
                   "mount notification did not normalize its file URL")

    fixture.mounted = [URL(string: "file:///Volumes/Work%20Disk/./")!]
    fixture.monitor.refresh()
    fixture.expect([], "equivalent snapshot URL changed the registered roots")
    fixture.monitor.didUnmount(URL(fileURLWithPath: "/Volumes/Work Disk", isDirectory: false))
    fixture.expect([[root]], "equivalent unmount URL left a stale registration")
}

// A transient failed read preserves known roots while explicit events still win.
do {
    let fixture = Fixture([root, t9])
    fixture.monitor.refresh()
    fixture.expect([[root, t9]], "failed-read fixture did not initialize")
    fixture.mounted = nil
    fixture.monitor.refresh()
    fixture.expect([], "failed enumeration discarded a known volume")

    fixture.monitor.didMount(URL(fileURLWithPath: archive))
    fixture.expect([[root, t9], [root, t9, archive]],
                   "mount during failed enumeration lost known roots")
    fixture.monitor.didUnmount(URL(fileURLWithPath: t9))
    fixture.expect([[root, archive]], "unmount during failed enumeration was ignored")
    fixture.monitor.refresh()
    fixture.expect([], "failed read restored an explicitly unmounted volume")
}

// A wake must renew every external root, reconcile missed device changes, and
// preserve the full previous set if the mount table is temporarily unavailable.
do {
    let fixture = Fixture([root, t9])
    fixture.monitor.refresh()
    fixture.expect([[root, t9]], "wake fixture did not initialize")
    fixture.mounted = [root, archive].map { URL(fileURLWithPath: $0, isDirectory: true) }
    fixture.monitor.didWake()
    fixture.expect([[root], [root, archive]], "wake failed to reconcile device changes")

    fixture.mounted = nil
    fixture.monitor.didWake()
    fixture.expect([[root], [root, archive]], "failed wake enumeration lost known roots")
    fixture.monitor.refresh()
    fixture.expect([], "failed read after wake changed the restored roots")
}

// Root is registered even when the first read fails, and cannot be removed by
// a volume notification or an empty snapshot.
do {
    let fixture = Fixture(nil)
    fixture.monitor.refresh()
    fixture.expect([[root]], "initial failed enumeration never registered root")
    fixture.monitor.refresh()
    fixture.expect([], "repeated failed enumeration redundantly registered root")
    fixture.monitor.didUnmount(URL(fileURLWithPath: root))
    fixture.expect([], "unmount notification removed the permanent root")
    fixture.mounted = []
    fixture.monitor.didMount(URL(fileURLWithPath: root))
    fixture.expect([[root]], "root mount notification removed the permanent root")
    fixture.monitor.didWake()
    fixture.expect([[root]], "wake with no external volumes removed the permanent root")
}

print("PASS: startup, late mounts, same-path remounts, normalization, stale snapshots, failed reads, wake rebinding")
