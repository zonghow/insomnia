import Foundation
import IOKit.pwr_mgt

enum SleepAssertionError: LocalizedError {
    case creationFailed(name: String, code: IOReturn)

    var errorDescription: String? {
        switch self {
        case let .creationFailed(name, code):
            "Failed to create \(name) power assertion. IOKit error code: \(code)."
        }
    }
}

final class SleepAssertionController {
    private let nullAssertionID: IOPMAssertionID = 0

    private var displayAssertionID: IOPMAssertionID = 0
    private var systemAssertionID: IOPMAssertionID = 0

    private(set) var isEnabled = false

    func setEnabled(_ isEnabled: Bool) throws {
        if isEnabled {
            try enable()
        } else {
            disable()
        }
    }

    func disable() {
        if displayAssertionID != nullAssertionID {
            IOPMAssertionRelease(displayAssertionID)
            displayAssertionID = nullAssertionID
        }

        if systemAssertionID != nullAssertionID {
            IOPMAssertionRelease(systemAssertionID)
            systemAssertionID = nullAssertionID
        }

        isEnabled = false
    }

    deinit {
        disable()
    }

    private func enable() throws {
        guard !isEnabled else {
            return
        }

        let displayID = try createAssertion(
            type: kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            name: "StayAwake prevents display sleep"
        )

        do {
            let systemID = try createAssertion(
                type: kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
                name: "StayAwake prevents idle system sleep"
            )

            displayAssertionID = displayID
            systemAssertionID = systemID
            isEnabled = true
        } catch {
            IOPMAssertionRelease(displayID)
            throw error
        }
    }

    private func createAssertion(type: CFString, name: String) throws -> IOPMAssertionID {
        var assertionID: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithName(
            type,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            name as CFString,
            &assertionID
        )

        guard result == kIOReturnSuccess else {
            throw SleepAssertionError.creationFailed(name: name, code: result)
        }

        return assertionID
    }
}
