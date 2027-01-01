//
//  Defaults.swift
//  OpenInTerminalCore
//
//  Created by Jianing Wang on 2019/4/21.
//  Copyright © 2019 Jianing Wang. All rights reserved.
//

import Foundation

/// App-group suite that used to back every setting.
///
/// Recent macOS releases only grant access to a group container whose identifier is
/// prefixed with the signing team ID. For this un-prefixed identifier each read and write
/// is rejected (`containermanagerd`: "Requestor's signature does not allow it to access a
/// TCC-protected group container"), so values written here never reach disk and are lost
/// on relaunch (#294). It is only consulted to migrate settings written by older versions.
let GroupDefaults = UserDefaults(suiteName: Constants.Id.Group)

/// current defaults
public var Defaults: UserDefaults = {
    let bundleId = Bundle.main.bundleIdentifier
    let defaults = UserDefaults.standard
    if bundleId == Constants.Id.FinderExtension {
        // the sandboxed extension mirrors the settings shared by the main app into its own defaults
        SharedSettings.load(into: defaults)
    } else if bundleId != Constants.Id.OpenInTerminalLite &&
                bundleId != Constants.Id.OpenInEditorLite {
        SharedSettings.migrateGroupSuite(into: defaults)
    }
    return defaults
}()

public class DefaultsKeys {
    fileprivate init() {}
}

public class DefaultsKey<ValueType>: DefaultsKeys {
    let _key: String
    
    init(_ key: String) {
        self._key = key
    }
}

public extension DefaultsKeys {
    // Preferences - General
    static let firstSetup = DefaultsKey<Bool>("FirstSetup")
    static let launchAtLogin = DefaultsKey<Bool>("LaunchAtLogin")
    static let quickToggle = DefaultsKey<Bool>("QuickToggle")
    static let quickToggleType = DefaultsKey<String>("QuickToggleType")
    static let hideStatusItem = DefaultsKey<Bool>("HideStatusItem")
    static let hideContextMenuItems = DefaultsKey<Bool>("HideContextMenuItems")
    static let contextMenuUseSubmenu = DefaultsKey<Bool>("ContextMenuUseSubmenu")
    static let defaultTerminal = DefaultsKey<String>("DefaultTerminal")
    static let defaultEditor = DefaultsKey<String>("DefaultEditor")
    // Preferences - Custom
    static let terminalNewOption = DefaultsKey<String>("TerminalNewOption")
    static let iTermNewOption = DefaultsKey<String>("iTermNewOption")
    static let customMenuOptions = DefaultsKey<Data>("CustomMenuOptions")
    static let customMenuApplyToToolbar = DefaultsKey<Bool>("CustomMenuApplyToToolbar")
    static let customMenuApplyToContext = DefaultsKey<Bool>("CustomMenuApplyToContext")
    static let customMenuIconOption = DefaultsKey<String>("CustomMenuIconOption")
    static let pathEscapeOption = DefaultsKey<Bool>("PathEscapeOption")
    static let kittyCommand = DefaultsKey<String>("KittyCommand")
    static let onlyActivateShortcutsInFinder = DefaultsKey<Bool>("OnlyActivateShortcutsInFinder")
    static let neovimCommand = DefaultsKey<String>("NeovimCommand")
    static let gitkrakenCommand = DefaultsKey<String>("GitkrakenCommand")
    
    // for Lite
    static let liteDefaultTerminal = DefaultsKey<String>("LiteDefaultTerminal")
    static let liteDefaultEditor = DefaultsKey<String>("LiteDefaultEditor")
}

public extension UserDefaults {
    subscript(key: DefaultsKey<String>) -> String? {
        get { return string(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<Bool>) -> Bool {
        get { return bool(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<Int>) -> Int {
        get { return integer(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<Float>) -> Float {
        get { return float(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<Double>) -> Double {
        get { return double(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<URL>) -> URL? {
        get { return url(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<Any>) -> Any? {
        get { return value(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<[Any]>) -> [Any]? {
        get { return array(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<Data>) -> Data? {
        get { return data(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<[String : Any]>) -> [String : Any]? {
        get { return dictionary(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
    subscript(key: DefaultsKey<[String]>) -> [String]? {
        get { return stringArray(forKey: key._key) }
        set { set(newValue, forKey: key._key) }
    }
}

/// Settings the Finder extension needs to build its menus.
///
/// The main app is not sandboxed and keeps its settings in its own defaults domain, which a
/// sandboxed extension cannot read, and the app-group container that used to bridge the two
/// is rejected on recent macOS (see `GroupDefaults`). The main app therefore mirrors these
/// keys into a plist inside the extension's `Application Scripts` directory, the one location
/// the sandbox lets the extension read, and the extension copies them into its own defaults.
public enum SharedSettings {

    private static let keys = [
        DefaultsKeys.hideContextMenuItems._key,
        DefaultsKeys.contextMenuUseSubmenu._key,
        DefaultsKeys.customMenuApplyToToolbar._key,
        DefaultsKeys.customMenuApplyToContext._key,
        DefaultsKeys.customMenuOptions._key,
        DefaultsKeys.customMenuIconOption._key,
        DefaultsKeys.pathEscapeOption._key,
        DefaultsKeys.defaultTerminal._key,
        DefaultsKeys.defaultEditor._key,
        DefaultsKeys.terminalNewOption._key,
        DefaultsKeys.iTermNewOption._key,
        DefaultsKeys.kittyCommand._key,
        DefaultsKeys.neovimCommand._key,
        DefaultsKeys.gitkrakenCommand._key,
    ]

    private static let fileName = "SharedSettings.plist"
    private static var lastSyncedData: Data?

    private static var fileURL: URL? {
        guard var directory = try? FileManager.default.url(for: .applicationScriptsDirectory,
                                                           in: .userDomainMask,
                                                           appropriateFor: nil,
                                                           create: true) else { return nil }
        // The main app resolves to its own scripts directory; the extension's is a sibling of it.
        if Bundle.main.bundleIdentifier != Constants.Id.FinderExtension {
            directory.deleteLastPathComponent()
            directory.appendPathComponent(Constants.Id.FinderExtension, isDirectory: true)
        }
        return directory.appendingPathComponent(fileName)
    }

    /// Main app: one-time import of settings that older versions stored in the app group.
    static func migrateGroupSuite(into defaults: UserDefaults) {
        guard defaults.object(forKey: DefaultsKeys.firstSetup._key) == nil,
              let legacy = GroupDefaults?.persistentDomain(forName: Constants.Id.Group) else { return }
        for (key, value) in legacy {
            defaults.set(value, forKey: key)
        }
        logw("Migrated \(legacy.count) settings from the app group")
    }

    /// Main app: mirror the extension-facing settings and keep the copy in sync.
    public static func startExporting(from defaults: UserDefaults) {
        export(from: defaults)
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification,
                                               object: nil, queue: nil) { _ in
            export(from: defaults)
        }
    }

    private static func export(from defaults: UserDefaults) {
        var values: [String: Any] = [:]
        for key in keys {
            if let value = defaults.object(forKey: key) {
                values[key] = value
            }
        }
        guard let url = fileURL,
              let data = try? PropertyListSerialization.data(fromPropertyList: values, format: .xml, options: 0),
              data != lastSyncedData else { return }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            lastSyncedData = data
        } catch {
            logw("export shared settings failed: \(error)")
        }
    }

    /// Finder extension: pick up the settings the main app has shared, if they changed.
    public static func load(into defaults: UserDefaults) {
        guard let url = fileURL, let data = try? Data(contentsOf: url), data != lastSyncedData else { return }
        guard let values = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else { return }
        for key in keys {
            if let value = values[key] {
                defaults.set(value, forKey: key)
            } else {
                defaults.removeObject(forKey: key)
            }
        }
        lastSyncedData = data
    }

}
