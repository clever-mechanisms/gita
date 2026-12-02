import AppKit

extension HistoryTextCell: InterfaceFontRefreshing {
    func interfaceFontChanged() { if let next = InterfaceFont.replacement(for: font) { font = next } }
}
