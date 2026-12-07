//
//  Compat.swift
//  Downer
//
//  Back-deployment helpers for macOS 13 Ventura. Each helper uses the newer API where
//  it exists and a close equivalent (or nothing, for purely decorative effects) on macOS 13.
//

import AppKit
import SwiftUI

// MARK: - onChange with old and new values (macOS 14 API)

extension View {
    /// `onChange(of:_:)` with the old and the new value, available on macOS 13 too.
    @ViewBuilder
    func onChangeCompat<V: Equatable>(
        of value: V,
        _ action: @escaping (_ oldValue: V, _ newValue: V) -> Void
    ) -> some View {
        if #available(macOS 14.0, *) {
            onChange(of: value, action)
        } else {
            modifier(LegacyOnChange(value: value, action: action))
        }
    }
}

/// On macOS 13 the closure is built during the previous render, so a capture list
/// holds the old value (the pattern Apple documents for `onChange(of:perform:)`).
private struct LegacyOnChange<V: Equatable>: ViewModifier {
    let value: V
    let action: (V, V) -> Void

    func body(content: Content) -> some View {
        content.onChange(of: value, perform: { [value] newValue in
            action(value, newValue)
        })
    }
}

// MARK: - SF Symbol effects (macOS 14 API)

extension View {
    /// Symbol swaps animate with the Replace effect on macOS 14+, and cross-fade on macOS 13.
    @ViewBuilder
    func symbolReplaceTransition() -> some View {
        if #available(macOS 14.0, *) {
            contentTransition(.symbolEffect(.replace))
        } else {
            contentTransition(.opacity)
        }
    }

    /// One bounce each time `value` changes (macOS 14+; no effect on macOS 13).
    @ViewBuilder
    func symbolBounce<V: Equatable>(value: V) -> some View {
        if #available(macOS 14.0, *) {
            symbolEffect(.bounce, value: value)
        } else {
            self
        }
    }

    /// A pulse while `isActive` (macOS 14+; no effect on macOS 13).
    @ViewBuilder
    func symbolPulse(isActive: Bool) -> some View {
        if #available(macOS 14.0, *) {
            symbolEffect(.pulse, isActive: isActive)
        } else {
            self
        }
    }
}

// MARK: - Scrolling (macOS 14 API)

extension View {
    /// Starts a scroll view at its top on macOS 14+ (the default on macOS 13 anyway).
    @ViewBuilder
    func defaultScrollAnchorTop() -> some View {
        if #available(macOS 14.0, *) {
            defaultScrollAnchor(.top)
        } else {
            self
        }
    }
}

// MARK: - Settings link (macOS 14 API)

/// `SettingsLink` on macOS 14+. On macOS 13 a button sends `showSettingsWindow:`,
/// which is how SwiftUI's Settings scene is opened there.
struct OpenSettingsLink<Label: View>: View {
    @ViewBuilder var label: () -> Label

    var body: some View {
        if #available(macOS 14.0, *) {
            SettingsLink(label: label)
        } else {
            Button(action: Self.openSettingsWindow, label: label)
        }
    }

    @MainActor static func openSettingsWindow() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }
}
