import Foundation

/// Refreshing the stat data of a stale index.
///
/// Gita reads status with `--no-optional-locks`, so the index is never rewritten by its reads. When the index's
/// stat data is stale (right after a clone or a checkout by another tool, files written in the same second as the
/// index), every status compares file contents again: VS Code 0.88 s instead of 0.13 s, Kubernetes 0.47 s instead
/// of 0.16 s. `git update-index -q --refresh` records the current stat data once. It changes no staged content.
/// Whether `git update-index --refresh` pays in a repository. A refresh is judged by the first status read that
/// starts after it ends (one already running still compares the old stat data), against the status time before it;
/// a refresh that fails leaves the verdict as it was. `useless` holds for the service's life: a large checkout is
/// simply slow.
enum IndexRefreshTrial: Equatable {
    case allowed
    /// `update-index` is running: status reads meanwhile are not judged.
    case running
    case judging(before: Duration, since: ContinuousClock.Instant)
    case useless
}

extension GitWorkingTreeService {
    /// A status read at least this slow is worth refreshing the index for.
    static let slowStatus = Duration.milliseconds(250)
    /// One refresh per repository in this long, whatever the status takes.
    static let indexRefreshInterval = Duration.seconds(60)

    /// A refresh that leaves status at more than this share of its time did not help (a large checkout is simply
    /// slow): the index is then left alone.
    static let usefulRefresh = 0.8

    /// Records how long a status read took, and whether the refresh that ended before it started helped.
    func noteStatus(_ duration: Duration, startedAt start: ContinuousClock.Instant = .now) {
        index.withLock { state in
            if case .judging(let before, let since) = state.trial, start >= since {
                state.trial = duration > before * Self.usefulRefresh ? .useless : .allowed
            }
            state.lastDuration = duration
        }
    }

    func indexRefreshWouldHelp(now: ContinuousClock.Instant = .now) -> Bool {
        let state = index.withLock { $0 }
        guard state.trial != .useless, state.lastDuration >= Self.slowStatus, let directory = state.directory else {
            return false
        }
        if let last = state.lastRefresh, now - last < Self.indexRefreshInterval { return false }
        return !FileManager.default.fileExists(atPath: directory.appendingPathComponent("index.lock").path)
    }

    func refreshIndex() async throws {
        let (before, previous) = index.withLock { state in
            state.lastRefresh = .now
            let previous: IndexRefreshTrial = state.trial == .useless ? .useless : .allowed
            state.trial = .running
            return (state.lastDuration, previous)
        }
        do {
            let root = try await queries.executor.repositoryRoot()
            let hardening = await FSMonitorHardening.shared.readOptions(root: root, runner: queries.executor.runner)
            try await queries.executor.mutate { git in
                _ = try await git.execute(
                    GitArguments.noHooks + hardening + ["update-index", "-q", "--refresh"], timeout: 120,
                    allowFailure: true, mutation: true)
            }
        } catch {
            index.withLock { $0.trial = previous }
            throw error
        }
        index.withLock { state in
            state.trial = .judging(before: before, since: .now)
            state.lastDuration = .zero
        }
    }
}
