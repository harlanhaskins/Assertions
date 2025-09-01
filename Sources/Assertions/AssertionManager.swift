import Foundation
import OrderedCollections

/// An eraser protocol to interact with an arbitrary assertion manager.
public protocol AssertionManaging: AnyObject {
    func invalidateAssertion(_ assertion: borrowing Assertion)
    func isTrackingAssertion(_ assertion: borrowing Assertion) -> Bool
    var hasAssertion: Bool { get }
}

/// Receives synchronous updates when the assertion manager's set of assertions changes.
public protocol AssertionManagerDelegate: AnyObject {
    func assertionManagerDidChangeAssertions(_: AssertionManaging)
}

/// An AssertionManager manages access to a shared resource. Currently, this is only set up for boolean flags (whether
/// any requestors are requesting the resource) but could be expanded in the future to support clients providing values
/// and one of those values being chosen.
///
/// For example:
/// ```
/// // Create an assertion manager to manage the shared sidebar state.
/// let isSidebarClosed = AssertionManager<Bool>("SidebarClosed")
///
/// // ViewA requests the sidebar to be closed
/// viewA.sidebarAssertion = isSidebarClosed.acquireAssertion(reason: "ViewA")
///
/// print(isSidebarClosed.value) // prints 'true'
///
/// // ViewB requests the sidebar to be closed
/// viewB.sidebarAssertion = isSidebarClosed.acquireAssertion(reason: "ViewB")
///
/// print(isSidebarClosed.value) // prints 'true'
///
/// // ViewA no longer needs the sidebar closed.
/// viewA.sidebarAssertion.invalidate()
///
/// // The assertion is still taken since viewB has the assertion.
/// print(isSidebarClosed.value) // prints 'true'
///
/// // ViewB gives up the assertion completely (or itself gets deallocated)
/// viewB.sidebarAssertion = nil
///
/// // The assertion is still taken since viewB has the assertion.
/// print(isSidebarClosed.value) // prints 'false'
/// ```
///
/// AssertionManager is `@Observable` so clients can observe the state of `value`. To receive synchronous updates,
/// register yourself as the `delegate` instead.
@Observable
public final class AssertionManager<Value: AssertionValue>: CustomStringConvertible, AssertionManaging {
    struct ActiveAssertion {
        var reason: String
        var value: Value
    }

    public let label: String
    public weak var delegate: AssertionManagerDelegate?
    private var assertions = OrderedDictionary<UUID, ActiveAssertion>() {
        didSet {
            delegate?.assertionManagerDidChangeAssertions(self)
        }
    }

    /// Creates an AssertionManager managing access to a shared resource. The label is purely for logging purposes.
    public init(_ label: String) {
        self.label = label
    }

    /// Tells whether any active, valid assertions are currently alive.
    public var hasAssertion: Bool {
        !assertions.isEmpty
    }

    /// Acquires an assertion that holds onto this resource. You are encouraged to provide a reason for keeping
    /// the resource.
    public func acquireAssertion(reason: String = "<unspecified>", value: Value) -> Assertion {
        let assertion = Assertion(manager: self)
        assertions[assertion.id] = ActiveAssertion(reason: reason, value: value)
        return assertion
    }

    /// Acquires an assertion that holds onto this resource. You are encouraged to provide a reason for keeping
    /// the resource.
    public func acquireAssertion(reason: String = "<unspecified>") -> Assertion where Value == Bool {
        let assertion = Assertion(manager: self)
        assertions[assertion.id] = ActiveAssertion(reason: reason, value: true)
        return assertion
    }

    /// Tells whether the manager is currently tracking a given assertion.
    public func isTrackingAssertion(_ assertion: borrowing Assertion) -> Bool {
        assertion.manager === self &&
            assertions[assertion.id] != nil
    }

    /// Invalidates a specific assertion.
    public func invalidateAssertion(_ assertion: borrowing Assertion) {
        assertions[assertion.id] = nil
    }

    /// The current aggregate value of all assertions, following the reduction behavior defined in AssertionValue.
    public var value: Value {
        var value = Value.defaultValue
        for (_, assertion) in assertions {
            Value.reduce(into: &value, nextValue: assertion.value)
        }
        return value
    }

    /// Invalidates all assertions tracked by this manager and resets `hasAssertion` to `false`.
    public func invalidateAllAssertions() {
        assertions.removeAll()
    }

    /// A description of the assertion manager as well as all the individual reasons for the assertion.
    public var description: String {
        var lines = ["AssertionManager<\(_typeName(Value.self, qualified: false))>(\(label)): Value: \(value), Has Assertion: \(hasAssertion)"]
        let reasons = assertions.map { id, assertion in
            #"""
                - \#(id.shortID)
                    value: \#(assertion.value)
                    reason: "\#(assertion.reason)"
            """#
        }
        lines.append(contentsOf: reasons)
        return lines.joined(separator: "\n")
    }
}
