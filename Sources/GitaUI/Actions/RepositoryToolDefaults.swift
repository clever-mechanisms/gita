import Foundation

@MainActor
enum RepositoryToolDefaults {
    static let flightHistoryPrefix = "Gita.AgentControl.FlightHistory."
    static let bucketSelectionPrefix = "Gita.CommitBucketsWindow.selection."
    private static let migrationKey = "Gita.RepositoryToolDefaults.migratedFromStandard"

    static let store: UserDefaults = {
        let defaults = Preference.store
        migrate(from: .standard, to: defaults)
        return defaults
    }()

    /// Older development builds wrote these repository keys in the installed app's domain.
    /// Copy them once so clearing a recorder or changing a selection stays local to this build.
    static func migrate(from legacy: UserDefaults, to defaults: UserDefaults) {
        guard legacy !== defaults, !defaults.bool(forKey: migrationKey) else { return }
        for (key, value) in legacy.dictionaryRepresentation() {
            if key.hasPrefix(flightHistoryPrefix), let saved = value as? [String] {
                let current = defaults.stringArray(forKey: key) ?? []
                let known = Set(current)
                defaults.set(current + saved.filter { !known.contains($0) }, forKey: key)
            } else if key.hasPrefix(bucketSelectionPrefix), defaults.object(forKey: key) == nil {
                defaults.set(value, forKey: key)
            }
        }
        defaults.set(true, forKey: migrationKey)
    }
}
