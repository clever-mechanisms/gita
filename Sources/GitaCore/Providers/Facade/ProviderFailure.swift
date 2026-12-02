/// The facade presents the bounded diagnostic supplied by the adapter.
typealias ProviderFailure = ProviderCommandFailure

extension ProviderFailure {
    func detailReport(for target: ProviderTarget) -> ProviderDetailReport {
        ProviderDetailReport(target: target, failure: self)
    }
}
