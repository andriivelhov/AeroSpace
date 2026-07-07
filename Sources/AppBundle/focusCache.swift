@MainActor private var lastKnownNativeFocusedWindowId: UInt32? = nil

/// The data should flow (from nativeFocused to focused) and
///                      (from nativeFocused to lastKnownNativeFocusedWindowId)
/// Alternative names: takeFocusFromMacOs, syncFocusFromMacOs
@MainActor func updateFocusCache(_ nativeFocused: Window?) {
    if nativeFocused?.parent is MacosPopupWindowsContainer {
        return
    }
    if nativeFocused?.windowId != lastKnownNativeFocusedWindowId {
        // EXPERIMENTAL (#1097, app-quit): don't follow macOS to the replacement app it auto-focused
        // after the focused app quit and emptied our workspace. Record it as "seen" (below) so we
        // don't keep re-triggering, but stay on the empty workspace.
        if shouldSuppressFocusAdoption(of: nativeFocused) {
            // hold the empty workspace — skip focusWindow()
        } else {
            // A focus change we are following — the user is interacting again, so stop holding.
            clearStayOnEmptyWorkspaceGuard()
            _ = nativeFocused?.focusWindow()
        }
        lastKnownNativeFocusedWindowId = nativeFocused?.windowId
    }
    nativeFocused?.macAppUnsafe.lastNativeFocusedWindowId = nativeFocused?.windowId
}
