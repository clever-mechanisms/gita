/// The resolved identity of the primary remote and the configured names recognized by the same resolver.
struct HostedRemotes<Remote: Sendable & Equatable>: Sendable, Equatable {
    var primary: Remote?
    var names: Set<String> = []
}
