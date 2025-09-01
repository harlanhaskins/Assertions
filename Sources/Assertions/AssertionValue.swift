/// Defines a value that can be associated with a requested assertion.
/// Assertion values are reduced dynamically to provide a final resolved value for a given assertion. It is up to the
/// type implementing this protocol to determine its own reduction behavior.
public protocol AssertionValue {
    /// The default value, if no assertions are taken.
    static var defaultValue: Self { get }

    /// A function that determines, given an aggregate assertion value and a new assertion value, what the combined
    /// assertion should be.
    /// For example, a hypothetical LogLevel might choose to increase the severity of the aggregate log level if any
    /// logs are errors.
    /// ```
    /// value = value.isMoreSevere(than: nextValue) ? value : nextValue
    /// ```
    /// Assertion values are reduced in the order they were taken. For example, if you take out
    /// 3 logging assertions:
    ///
    /// ```
    /// let level1 = logManager.acquireAssertion(value: .error)
    /// let level1 = logManager.acquireAssertion(value: .warning)
    /// let level1 = logManager.acquireAssertion(value: .debug)
    /// ```
    /// Reduce will be called with `[.error, .warning, .debug]`
    static func reduce(into value: inout Self, nextValue: Self)
}

extension Bool: AssertionValue {
    /// By default, boolean assertions are false.
    public static var defaultValue: Bool { false }

    /// If any of the assertions request true, then the aggregate result is true.
    public static func reduce(into value: inout Bool, nextValue: Bool) {
        value = value || nextValue
    }
}
