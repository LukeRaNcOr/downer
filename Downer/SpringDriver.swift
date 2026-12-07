//
//  SpringDriver.swift
//  Downer
//
//  Runs a CriticallyDampedSpring frame by frame, in step with the display. Unlike a SwiftUI
//  animation, the current value is always known, so a new gesture can grab the content
//  mid-settle and carry on from exactly where it is, with its speed.
//

import AppKit
import QuartzCore

@MainActor
final class SpringDriver: NSObject {
    private var spring: CriticallyDampedSpring?
    private var start: CFTimeInterval = 0
    /// A CADisplayLink on macOS 14+, a 120 Hz timer on macOS 13 (where NSScreen has no display link).
    private var link: AnyObject?

    /// The most recent value handed to `onUpdate`.
    private(set) var value: CGFloat = 0
    var onUpdate: (CGFloat) -> Void = { _ in }
    /// Called once when a settle reaches its target (not when stopped by a new gesture).
    var onFinish: () -> Void = {}
    var isRunning: Bool { spring != nil }

    func animate(from origin: CGFloat, to target: CGFloat, velocity: CGFloat, stiffness: CGFloat = 220) {
        spring = CriticallyDampedSpring(from: origin, to: target, velocity: velocity, stiffness: stiffness)
        value = origin
        start = CACurrentMediaTime()
        if link == nil {
            if #available(macOS 14.0, *) {
                let displayLink = (NSScreen.main ?? NSScreen.screens[0]).displayLink(target: self, selector: #selector(tick(_:)))
                displayLink.add(to: .main, forMode: .common)
                link = displayLink
            } else {
                let timer = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
                    MainActor.assumeIsolated { self?.step() }
                }
                RunLoop.main.add(timer, forMode: .common)
                link = timer
            }
        }
    }

    /// Stops and returns the value on screen, so a gesture can take over from it.
    @discardableResult
    func stop() -> CGFloat {
        spring = nil
        Self.invalidate(link)
        link = nil
        return value
    }

    private static func invalidate(_ link: AnyObject?) {
        if let timer = link as? Timer {
            timer.invalidate()
        } else if #available(macOS 14.0, *), let displayLink = link as? CADisplayLink {
            displayLink.invalidate()
        }
    }

    @objc private func tick(_ sender: Any) { step() }

    private func step() {
        guard let spring else { stop(); return }
        let t = CACurrentMediaTime() - start
        if spring.isSettled(at: t) {
            value = spring.target
            onUpdate(value)
            stop()
            onFinish()
        } else {
            value = spring.position(at: t)
            onUpdate(value)
        }
    }

    deinit {
        MainActor.assumeIsolated { Self.invalidate(link) }
    }
}
