import Foundation
import Testing

@testable import Assertions

/// A custom assertion value for priority levels with min reduction
enum Priority: Int, AssertionValue {
    case low = 100
    case medium = 50
    case high = 10

    static var defaultValue: Priority { .low }

    /// Reduces by taking the minimum value (highest priority)
    static func reduce(into value: inout Priority, nextValue: Priority) {
        if nextValue.rawValue < value.rawValue {
            value = nextValue
        }
    }
}

/// A custom assertion value for volume levels with max reduction
enum Volume: Int, AssertionValue {
    case muted = 0
    case low = 25
    case medium = 50
    case high = 75
    case maximum = 100

    static var defaultValue: Volume { .muted }

    /// Reduces by taking the maximum value
    static func reduce(into value: inout Volume, nextValue: Volume) {
        if nextValue.rawValue > value.rawValue {
            value = nextValue
        }
    }
}

/// A custom assertion value that demonstrates complex reduction behavior
struct UIConfiguration: AssertionValue, Equatable {
    var backgroundColor: String
    var fontScale: Float

    static var defaultValue: UIConfiguration {
        UIConfiguration(backgroundColor: "default", fontScale: 1.0)
    }

    static func reduce(into value: inout UIConfiguration, nextValue: UIConfiguration) {
        // Special case reduction rules
        if value.backgroundColor != "priority-override" {
            value.backgroundColor = nextValue.backgroundColor
        }

        // Always take the highest font scale
        if nextValue.fontScale > value.fontScale {
            value.fontScale = nextValue.fontScale
        }
    }
}

@Suite(.serialized)
struct AssertionManagerTests {
    // MARK: - Boolean Assertion Tests

    @Test("Boolean assertion manager has false as default value")
    func booleanAssertionManager_defaultValueIsFalse() {
        let manager = AssertionManager<Bool>("TestAssertion")
        #expect(!manager.value)
        #expect(!manager.hasAssertion)
    }

    @Test("Boolean assertion manager reports true when assertion is acquired")
    func booleanAssertionManager_singleAssertionMakesValueTrue() {
        let manager = AssertionManager<Bool>("TestAssertion")
        let assertion: Assertion = manager.acquireAssertion(reason: "Test assertion")

        #expect(manager.value)
        #expect(manager.hasAssertion)

        let isValid = assertion.isValid
        #expect(isValid)

        assertion.invalidate()
        #expect(!manager.value)
        #expect(!manager.hasAssertion)
    }

    @Test("Boolean assertion manager handles multiple assertions correctly")
    func booleanAssertionManager_multipleAssertionsResolveCorrectly() {
        let manager = AssertionManager<Bool>("TestAssertion")

        // Add first assertion
        var assertion1: Assertion? = manager.acquireAssertion(reason: "First assertion")
        #expect(manager.value)

        // Add second assertion
        var assertion2: Assertion? = manager.acquireAssertion(reason: "Second assertion")
        #expect(manager.value)

        // Remove first assertion
        assertion1?.invalidate()
        assertion1 = nil
        #expect(manager.value) // Still true because second assertion remains

        // Remove second assertion
        assertion2?.invalidate()
        assertion2 = nil
        #expect(!manager.value) // Now false as no assertions remain
    }

    @Test("Boolean assertion manager can invalidate all assertions at once")
    func booleanAssertionManager_invalidateAllAssertions() {
        let manager = AssertionManager<Bool>("TestAssertion")

        let a: Assertion = manager.acquireAssertion(reason: "First assertion")
        let b: Assertion = manager.acquireAssertion(reason: "Second assertion")

        #expect(manager.value)
        #expect(manager.hasAssertion)

        manager.invalidateAllAssertions()

        #expect(!manager.value)
        #expect(!manager.hasAssertion)

        // Keep A and B alive beyond the invalidation call so they don't otherwise leave scope.

        withExtendedLifetime(a) {}
        withExtendedLifetime(b) {}
    }

    @Test("Assertion is automatically invalidated when it goes out of scope")
    func assertion_deinitInvalidates() {
        let manager = AssertionManager<Bool>("TestAssertion")

        do {
            let a: Assertion = manager.acquireAssertion(reason: "Scoped assertion")
            #expect(manager.hasAssertion)
            withExtendedLifetime(a) {}
        }

        // After leaving scope, assertion should be invalidated
        #expect(!manager.hasAssertion)
    }

    // MARK: - Priority Assertion Tests

    @Test("Priority assertion manager has low priority as default value")
    func priorityAssertionManager_defaultValueIsLow() {
        let manager = AssertionManager<Priority>("PriorityManager")
        #expect(manager.value == .low)
        #expect(!manager.hasAssertion)
    }

    @Test("Priority assertion manager chooses highest priority value through min reduction")
    func priorityAssertionManager_choosesHighestPriority() {
        let manager = AssertionManager<Priority>("PriorityManager")

        var lowAssertion: Assertion? = manager.acquireAssertion(reason: "Low priority", value: .low)
        #expect(manager.value == .low)

        var mediumAssertion: Assertion? = manager.acquireAssertion(reason: "Medium priority", value: .medium)
        #expect(manager.value == .medium) // Should choose medium as it's higher priority

        var highAssertion: Assertion? = manager.acquireAssertion(reason: "High priority", value: .high)
        #expect(manager.value == .high) // Should choose high as it's highest priority

        // Remove high, should revert to medium
        highAssertion?.invalidate()
        highAssertion = nil
        #expect(manager.value == .medium)

        // Remove medium, should revert to low
        mediumAssertion?.invalidate()
        mediumAssertion = nil
        #expect(manager.value == .low)

        // Remove low, should revert to default (low)
        lowAssertion?.invalidate()
        lowAssertion = nil
        #expect(manager.value == .low)
        #expect(!manager.hasAssertion)
    }

    // MARK: - Volume Assertion Tests

    @Test("Volume assertion manager has muted as default value")
    func volumeAssertionManager_defaultValueIsMuted() {
        let manager = AssertionManager<Volume>("VolumeManager")
        #expect(manager.value == .muted)
        #expect(!manager.hasAssertion)
    }

    @Test("Volume assertion manager chooses highest volume value through max reduction")
    func volumeAssertionManager_choosesHighestVolume() {
        let manager = AssertionManager<Volume>("VolumeManager")

        var lowAssertion: Assertion? = manager.acquireAssertion(reason: "Low volume", value: .low)
        #expect(manager.value == .low)

        var highAssertion: Assertion? = manager.acquireAssertion(reason: "High volume", value: .high)
        #expect(manager.value == .high) // Should choose high as it's highest volume

        var maxAssertion: Assertion? = manager.acquireAssertion(reason: "Maximum volume", value: .maximum)
        #expect(manager.value == .maximum) // Should choose maximum as it's highest volume

        // Remove max, should revert to high
        maxAssertion?.invalidate()
        maxAssertion = nil
        #expect(manager.value == .high)

        // Remove high, should revert to low
        highAssertion?.invalidate()
        highAssertion = nil
        #expect(manager.value == .low)

        // Remove low, should revert to default (muted)
        lowAssertion?.invalidate()
        lowAssertion = nil
        #expect(manager.value == .muted)
        #expect(!manager.hasAssertion)
    }

    // MARK: - Complex Reduction Behavior Tests

    @Test("Complex UIConfiguration value demonstrates custom field-specific reduction rules")
    func complexAssertionManager_demonstratesCustomReductionBehavior() {
        let manager = AssertionManager<UIConfiguration>("UIConfigManager")

        // Default values
        #expect(manager.value.backgroundColor == "default")
        #expect(manager.value.fontScale == 1.0)

        // First assertion with higher font scale
        var assertion1: Assertion? = manager.acquireAssertion(
            reason: "Larger text",
            value: UIConfiguration(backgroundColor: "blue", fontScale: 1.2)
        )
        #expect(manager.value.backgroundColor == "blue")
        #expect(manager.value.fontScale == 1.2)

        // Second assertion with different background but lower font scale
        var assertion2: Assertion? = manager.acquireAssertion(
            reason: "Different bg",
            value: UIConfiguration(backgroundColor: "green", fontScale: 1.1)
        )
        // The background should be the last one added, but font scale should take highest
        #expect(manager.value.backgroundColor == "green")
        #expect(manager.value.fontScale == 1.2)

        // Third assertion with priority override
        var assertion3: Assertion? = manager.acquireAssertion(
            reason: "Priority background override",
            value: UIConfiguration(backgroundColor: "priority-override", fontScale: 1.0)
        )
        // The background should be overridden, but font scale should still be highest
        #expect(manager.value.backgroundColor == "priority-override")
        #expect(manager.value.fontScale == 1.2)

        // Fourth assertion after priority override (override should take precedence
        var assertion4: Assertion? = manager.acquireAssertion(
            reason: "Red",
            value: UIConfiguration(backgroundColor: "red", fontScale: 1.0)
        )
        // The background should be overridden, but font scale should still be highest
        #expect(manager.value.backgroundColor == "priority-override")
        #expect(manager.value.fontScale == 1.2)

        // Remove priority override assertion, should be red
        assertion3?.invalidate()
        assertion3 = nil
        #expect(manager.value.backgroundColor == "red")
        #expect(manager.value.fontScale == 1.2)

        // Remove red, should fall back to green
        assertion4?.invalidate()
        assertion4 = nil
        #expect(manager.value.backgroundColor == "green")
        #expect(manager.value.fontScale == 1.2)

        // Remove both remaining assertions
        assertion1?.invalidate()
        assertion1 = nil
        assertion2?.invalidate()
        assertion2 = nil

        // Should revert to defaults
        #expect(manager.value.backgroundColor == "default")
        #expect(manager.value.fontScale == 1.0)
    }

    // MARK: - Description Test

    @Test("Assertion manager description includes all assertion reasons")
    func assertionManager_descriptionContainsReasons() {
        let manager = AssertionManager<Bool>("TestManager")

        var assertion1: Assertion? = manager.acquireAssertion(reason: "First reason")
        var assertion2: Assertion? = manager.acquireAssertion(reason: "Second reason")

        let description = manager.description
        #expect(description.contains("TestManager"))
        #expect(description.contains("Has Assertion: true"))
        #expect(description.contains("First reason"))
        #expect(description.contains("Second reason"))

        assertion1?.invalidate()
        assertion1 = nil
        assertion2?.invalidate()
        assertion2 = nil
    }
}
