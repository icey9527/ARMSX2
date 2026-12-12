// iOS16Compat.swift — back-port layer so the SwiftUI frontend runs on iOS 16
// SPDX-License-Identifier: GPL-3.0+
//
//  * @Observable classes are now ObservableObject classes whose observable
//    stored properties use @Tracked. Every converted class (except the few
//    high-frequency ones that keep their own publisher) shares the publisher of
//    ObservationHub, and every view that reads them observes the hub, keeping
//    Observation's "read anything, get updated" behaviour (nested objects too).
//  * The *Compat modifiers call the real API on iOS 16.4/17/18 and fall back
//    on older systems.

import Combine
import SwiftUI
import UIKit

// MARK: - Observation back-port

final class ObservationHub: ObservableObject, @unchecked Sendable {
    static let shared = ObservationHub()
    let objectWillChange = ObservableObjectPublisher()
    private init() { HangWatchdog.start() }
}

@propertyWrapper
struct Tracked<Value> {
    var storage: Value

    init(wrappedValue: Value) {
        storage = wrappedValue
    }

    @available(*, unavailable, message: "@Tracked can only be used inside a class")
    var wrappedValue: Value {
        get { fatalError() }
        set { fatalError() }
    }

    static subscript<Owner: ObservableObject>(
        _enclosingInstance owner: Owner,
        wrapped wrappedKeyPath: ReferenceWritableKeyPath<Owner, Value>,
        storage storageKeyPath: ReferenceWritableKeyPath<Owner, Tracked<Value>>
    ) -> Value where Owner.ObjectWillChangePublisher == ObservableObjectPublisher {
        get { owner[keyPath: storageKeyPath].storage }
        set {
            if !trackedValuesEqual(owner[keyPath: storageKeyPath].storage, newValue),
               HubSendRecorder.record(Owner.self, Value.self),
               TrackedLoopDetector.shouldSend(wrappedKeyPath) {
                owner.objectWillChange.send()
            }
            owner[keyPath: storageKeyPath].storage = newValue
        }
    }
}

private func trackedValuesEqual<V>(_ lhs: V, _ rhs: V) -> Bool {
    guard let equatable = lhs as? any Equatable else { return false }
    return equatable.trackedIsEqual(to: rhs)
}

private extension Equatable {
    func trackedIsEqual(to other: Any) -> Bool {
        guard let other = other as? Self else { return false }
        return self == other
    }
}

/// Replacement for `Bindable(object).property` (iOS 17).
@MainActor
func BindableCompat<Object: ObservableObject>(_ object: Object) -> ObservedObject<Object>.Wrapper {
    ObservedObject(wrappedValue: object).projectedValue
}

// MARK: - onChange(of:initial:_:) (iOS 17)

extension View {
    @ViewBuilder
    func onChangeCompat<V: Equatable>(
        of value: V,
        initial: Bool = false,
        _ action: @escaping (_ oldValue: V, _ newValue: V) -> Void
    ) -> some View {
        if #available(iOS 17.0, *) {
            onChange(of: value, initial: initial, action)
        } else {
            modifier(LegacyOnChangeModifier(value: value, initial: initial, action: action))
        }
    }

    func onChangeCompat<V: Equatable>(
        of value: V,
        initial: Bool = false,
        _ action: @escaping () -> Void
    ) -> some View {
        onChangeCompat(of: value, initial: initial) { _, _ in action() }
    }
}

private struct LegacyOnChangeModifier<V: Equatable>: ViewModifier {
    let value: V
    let initial: Bool
    let action: (V, V) -> Void
    @State private var previous: V?

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard previous == nil else { return }
                previous = value
                if initial { action(value, value) }
            }
            .onChange(of: value) { newValue in
                let oldValue = previous ?? newValue
                previous = newValue
                action(oldValue, newValue)
            }
    }
}

// MARK: - Layout / scroll / focus / presentation modifiers

enum ContentMarginPlacementCompat {
    case automatic, scrollContent, scrollIndicators

    @available(iOS 17.0, *)
    var native: ContentMarginPlacement {
        switch self {
        case .automatic: return .automatic
        case .scrollContent: return .scrollContent
        case .scrollIndicators: return .scrollIndicators
        }
    }
}

enum ScrollBounceBehaviorCompat {
    case automatic, always, basedOnSize

    @available(iOS 16.4, *)
    var native: ScrollBounceBehavior {
        switch self {
        case .automatic: return .automatic
        case .always: return .always
        case .basedOnSize: return .basedOnSize
        }
    }
}

enum ButtonRepeatBehaviorCompat {
    case automatic, enabled, disabled

    @available(iOS 17.0, *)
    var native: ButtonRepeatBehavior {
        switch self {
        case .automatic: return .automatic
        case .enabled: return .enabled
        case .disabled: return .disabled
        }
    }
}

extension View {
    @ViewBuilder
    func contentMarginsCompat(
        _ edges: Edge.Set = .all,
        _ length: CGFloat?,
        for placement: ContentMarginPlacementCompat = .automatic
    ) -> some View {
        if #available(iOS 17.0, *) {
            contentMargins(edges, length, for: placement.native)
        } else {
            self
        }
    }

    @ViewBuilder
    func scrollTargetLayoutCompat() -> some View {
        if #available(iOS 17.0, *) { scrollTargetLayout() } else { self }
    }

    @ViewBuilder
    func focusEffectDisabledCompat() -> some View {
        if #available(iOS 17.0, *) { focusEffectDisabled() } else { self }
    }

    @ViewBuilder
    func focusableCompat(_ isFocusable: Bool) -> some View {
        if #available(iOS 17.0, *) { focusable(isFocusable) } else { self }
    }

    @ViewBuilder
    func buttonBorderShapeCircleCompat() -> some View {
        if #available(iOS 17.0, *) { buttonBorderShape(.circle) } else { buttonBorderShape(.capsule) }
    }

    @ViewBuilder
    func listSectionSpacingCompat(_ spacing: CGFloat) -> some View {
        if #available(iOS 17.0, *) { listSectionSpacing(spacing) } else { self }
    }

    @ViewBuilder
    func containerBackgroundNavigationCompat<S: ShapeStyle>(_ style: S) -> some View {
        if #available(iOS 18.0, *) { containerBackground(style, for: .navigation) } else { self }
    }

    /// iOS 16.4. On 16.0–16.3 the sheet keeps the system background.
    @ViewBuilder
    func presentationBackgroundCompat<S: ShapeStyle>(_ style: S) -> some View {
        if #available(iOS 16.4, *) { presentationBackground(style) } else { self }
    }

    /// iOS 16.4. Earlier systems use the default bounce.
    @ViewBuilder
    func scrollBounceBehaviorCompat(_ behavior: ScrollBounceBehaviorCompat, axes: Axis.Set = [.vertical]) -> some View {
        if #available(iOS 16.4, *) { scrollBounceBehavior(behavior.native, axes: axes) } else { self }
    }

    /// iOS 17. Earlier systems do not auto-repeat a held button.
    @ViewBuilder
    func buttonRepeatBehaviorCompat(_ behavior: ButtonRepeatBehaviorCompat) -> some View {
        if #available(iOS 17.0, *) { buttonRepeatBehavior(behavior.native) } else { self }
    }

    @ViewBuilder
    func navigationDestinationCompat<D: Hashable, C: View>(
        item: Binding<D?>,
        @ViewBuilder destination: @escaping (D) -> C
    ) -> some View {
        if #available(iOS 17.0, *) {
            navigationDestination(item: item, destination: destination)
        } else {
            navigationDestination(
                isPresented: Binding(
                    get: { item.wrappedValue != nil },
                    set: { if !$0 { item.wrappedValue = nil } }
                )
            ) {
                if let value = item.wrappedValue {
                    destination(value)
                }
            }
        }
    }

    @ViewBuilder
    func symbolReplaceTransitionCompat() -> some View {
        if #available(iOS 17.0, *) { contentTransition(.symbolEffect(.replace)) } else { self }
    }

    @ViewBuilder
    func symbolBounceCompat<V: Equatable>(value: V) -> some View {
        if #available(iOS 17.0, *) {
            contentTransition(.symbolEffect)
                .symbolEffect(.bounce, value: value)
        } else {
            self
        }
    }
}

// MARK: - Shape fill + stroke (iOS 17 chaining)

extension Shape {
    /// `.fill(a).stroke(b, lineWidth:)` is iOS 17; draw the stroke over the fill instead.
    func fillAndStrokeCompat<F: ShapeStyle, S: ShapeStyle>(
        _ fillStyle: F,
        stroke strokeStyle: S,
        lineWidth: CGFloat = 1
    ) -> some View {
        ZStack {
            self.fill(fillStyle)
            self.stroke(strokeStyle, lineWidth: lineWidth)
        }
    }
}

// MARK: - Animations (iOS 17)

extension Animation {
    static func smoothCompat(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation {
        if #available(iOS 17.0, *) {
            return .smooth(duration: duration, extraBounce: extraBounce)
        }
        return .spring(response: duration, dampingFraction: max(0.4, 1 - extraBounce))
    }

    static func snappyCompat(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation {
        if #available(iOS 17.0, *) {
            return .snappy(duration: duration, extraBounce: extraBounce)
        }
        return .spring(response: duration, dampingFraction: max(0.4, 0.85 - extraBounce))
    }

    static func springCompat(duration: TimeInterval = 0.5, bounce: Double = 0, blendDuration: Double = 0) -> Animation {
        if #available(iOS 17.0, *) {
            return .spring(duration: duration, bounce: bounce, blendDuration: blendDuration)
        }
        return .spring(response: duration, dampingFraction: max(0.1, 1 - bounce), blendDuration: blendDuration)
    }
}

// MARK: - ContentUnavailableView (iOS 17)

struct ContentUnavailableViewCompat: View {
    private let title: Text
    private let systemImage: String
    private let description: Text?

    init(_ titleKey: LocalizedStringKey, systemImage: String, description: Text? = nil) {
        self.title = Text(titleKey)
        self.systemImage = systemImage
        self.description = description
    }

    @_disfavoredOverload
    init<S: StringProtocol>(_ title: S, systemImage: String, description: Text? = nil) {
        self.title = Text(title)
        self.systemImage = systemImage
        self.description = description
    }

    var body: some View {
        if #available(iOS 17.0, *) {
            ContentUnavailableView {
                Label { title } icon: { Image(systemName: systemImage) }
            } description: {
                if let description { description }
            }
        } else {
            VStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 44))
                    .foregroundStyle(.secondary)
                title
                    .font(.title2.bold())
                if let description {
                    description
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - Diagnostics: notification loop detector (temporary)

enum TrackedLoopDetector {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var windowStart = Date()
    nonisolated(unsafe) private static var counts: [String: Int] = [:]
    nonisolated(unsafe) private static var reported: Set<String> = []
    static let threshold = 300

    /// false = this property is notifying in a tight loop; the send is skipped for the rest of the second.
    static func shouldSend(_ key: AnyKeyPath) -> Bool {
        lock.lock(); defer { lock.unlock() }
        let now = Date()
        if now.timeIntervalSince(windowStart) > 1 { windowStart = now; counts.removeAll() }
        let name = "\(key)"
        let n = (counts[name] ?? 0) + 1
        counts[name] = n
        guard n > threshold else { return true }
        if !reported.contains(name) {
            reported.insert(name)
            let stack = Thread.callStackSymbols.prefix(30).joined(separator: "\n")
            let msg = "@@TRACKED_LOOP@@ \(name) > \(threshold)/s\n\(stack)\n\n"
            NSLog("%@", msg)
            append(msg)
        }
        return false
    }

    private static func append(_ s: String) {
        guard let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let url = dir.appendingPathComponent("tracked-loop.log")
        let data = Data(s.utf8)
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(data); try? h.close()
        } else {
            try? data.write(to: url)
        }
    }
}
// MARK: - Diagnostics: main-thread hang watchdog (temporary)

import Darwin

enum HangWatchdog {
    nonisolated(unsafe) static var fd: Int32 = -1
    nonisolated(unsafe) static var mainThread: pthread_t?
    nonisolated(unsafe) static var lastPing: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()
    nonisolated(unsafe) static var started = false
    nonisolated(unsafe) static let frames = UnsafeMutablePointer<UnsafeMutableRawPointer?>.allocate(capacity: 256)

    static func start() {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { start() }
            return
        }
        guard !started else { return }
        started = true
        mainThread = pthread_self()
        if let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            fd = open(dir.appendingPathComponent("hang-stack.log").path, O_WRONLY | O_CREAT | O_APPEND, 0o644)
        }
        signal(SIGUSR2, hangSignalHandler)
        log("=== app start \(Date()) ===\n")

        let timer = Timer(timeInterval: 0.5, repeats: true) { _ in
            HangWatchdog.lastPing = CFAbsoluteTimeGetCurrent()
        }
        RunLoop.main.add(timer, forMode: .common)

        let monitor = Thread {
            var dumps = 0
            while dumps < 3 {
                Thread.sleep(forTimeInterval: 1)
                let stalled = CFAbsoluteTimeGetCurrent() - HangWatchdog.lastPing
                guard stalled > 4, let main = HangWatchdog.mainThread else { continue }
                dumps += 1
                HangWatchdog.log("\n=== MAIN THREAD HANG \(Int(stalled))s, dump \(dumps) ===\n")
                pthread_kill(main, SIGUSR2)
                Thread.sleep(forTimeInterval: 0.3)
                HangWatchdog.log(HubSendRecorder.report())
                Thread.sleep(forTimeInterval: 3)
            }
            HangWatchdog.log("=== watchdog done ===\n")
        }
        monitor.start()
    }

    static func log(_ s: String) {
        guard fd >= 0 else { return }
        s.withCString { _ = write(fd, $0, strlen($0)) }
    }
}

private func hangSignalHandler(_ sig: Int32) {
    let n = backtrace(HangWatchdog.frames, 256)
    backtrace_symbols_fd(HangWatchdog.frames, n, HangWatchdog.fd)
}
// MARK: - Diagnostics: who sends hub notifications during a hang (temporary)

enum HubSendRecorder {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var total = 0
    nonisolated(unsafe) private static var byType: [String: Int] = [:]
    nonisolated(unsafe) private static var bySite: [[UInt]: Int] = [:]
    nonisolated(unsafe) private static var since = Date()

    static func record<O, V>(_ owner: O.Type, _ value: V.Type) -> Bool {
        let frames = Array(Thread.callStackReturnAddresses.prefix(14).dropFirst(2).map { $0.uintValue })
        let key = "\(owner).\(value)"
        lock.lock()
        total += 1
        byType[key, default: 0] += 1
        bySite[frames, default: 0] += 1
        lock.unlock()
        return true
    }

    static func report() -> String {
        lock.lock()
        let t = total, types = byType, sites = bySite, start = since
        total = 0; byType = [:]; bySite = [:]; since = Date()
        lock.unlock()
        var s = "\n--- HUB SENDS: \(t) in \(String(format: "%.1f", Date().timeIntervalSince(start)))s ---\n"
        for (k, n) in types.sorted(by: { $0.value > $1.value }).prefix(10) { s += "  \(n)x \(k)\n" }
        for (frames, n) in sites.sorted(by: { $0.value > $1.value }).prefix(4) {
            s += "  site \(n)x:\n"
            for a in frames { s += "    \(symbol(a))\n" }
        }
        return s + "--- end hub sends ---\n"
    }

    private static func symbol(_ a: UInt) -> String {
        var info = Dl_info()
        guard let p = UnsafeRawPointer(bitPattern: a), dladdr(p, &info) != 0 else { return String(a, radix: 16) }
        let name = info.dli_sname.map { String(cString: $0) } ?? "?"
        let image = info.dli_fname.map { (String(cString: $0) as NSString).lastPathComponent } ?? "?"
        return "\(image) \(name)"
    }
}