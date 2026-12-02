import AppKit

extension PaletteItems {
    /// Every app command in `menu` and its submenus, named after its menu ("Repository"): what Gita put there, with
    /// its shortcut and whether it can run now. AppKit's extras (AutoFill, Dictation, the window list) and the
    /// field-editor commands stay out; they would act on the palette's search field.
    ///
    /// `isEnabled` validates an item as its menu would (it may retitle it: Open on GitHub); `aliases` are more
    /// words an action is found by.
    static func commands(
        in menu: NSMenu, group: String = "", skipping: Set<Selector> = [], aliases: [Selector: [String]] = [:],
        isEnabled: (NSMenuItem) -> Bool
    ) -> [PaletteItem] {
        menu.items.flatMap { item -> [PaletteItem] in
            if let submenu = item.submenu {
                return commands(
                    in: submenu, group: item.title, skipping: skipping, aliases: aliases, isEnabled: isEnabled)
            }
            guard let action = item.action, !item.isHidden, !skipping.contains(action), isAppCommand(item) else {
                return []
            }
            let enabled = isEnabled(item)
            return [command(item, group: group, keywords: aliases[action] ?? [], isEnabled: enabled)]
        }
    }

    /// A command Gita put in a menu: a `MenuAction`, a shell or Git selector, Hide or Minimize. Not Cut/Copy, not
    /// AutoFill (Passwords, Credit Cards), not Emoji & Symbols or the system window list. Workspace switches are
    /// their own palette kind.
    private static func isAppCommand(_ item: NSMenuItem) -> Bool {
        if item.identifier?.rawValue.hasPrefix("workspace.") == true { return false }
        if item is MenuAction { return true }
        guard let action = item.action else { return false }
        if AppDelegate.instancesRespond(to: action) { return true }
        if action == #selector(NSApplication.hide(_:)) || action == #selector(NSWindow.performMiniaturize(_:)) {
            return true
        }
        return RepositoryCommandResponder.instancesRespond(to: action)
            && !NSResponder.instancesRespond(to: action)
    }
}
