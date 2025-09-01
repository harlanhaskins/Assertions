import Foundation

/// An Assertion is an invalidatable object that identifies an active request for access to a shared resource.
/// When an Assertion goes out of scope, it will automatically invalidate itself within the owning assertion manager.
/// You can also manually invalidate an assertion by calling `invalidate()`. If you do so, the assertion cannot be
/// used after invalidation. Assertions cannot be copied; they must be stored to a location that manages its lifetime.
///
/// An assertion may be forcibly invalidated if the owner of the shared resource so chooses. If so, the `invalidate()`
/// call will have no effect.
public struct Assertion: ~Copyable {
    let id = UUID()
    weak var manager: (any AssertionManaging)?

    init(manager: any AssertionManaging) {
        self.manager = manager
    }

    public var isValid: Bool {
        guard let manager else { return false }
        return manager.isTrackingAssertion(self)
    }

    public consuming func invalidate() {
        manager?.invalidateAssertion(self)
        manager = nil
    }

    deinit {
        manager?.invalidateAssertion(self)
    }
}
