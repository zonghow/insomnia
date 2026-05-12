import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let launchAtLoginController = LaunchAtLoginController()
    private let sleepAssertionController = SleepAssertionController()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private var timedExpiryDate: Date?
    private var autoDisableTimer: Timer?

    private lazy var onMenuItem = makeMenuItem(
        title: "On",
        action: #selector(enableStayAwake(_:))
    )

    private lazy var offMenuItem = makeMenuItem(
        title: "Off",
        action: #selector(disableStayAwake(_:))
    )

    private lazy var keepAwakeFor15MinutesMenuItem = makeTimedEnableMenuItem(
        title: "Keep Awake for 15 Minutes",
        minutes: 15
    )

    private lazy var keepAwakeFor30MinutesMenuItem = makeTimedEnableMenuItem(
        title: "Keep Awake for 30 Minutes",
        minutes: 30
    )

    private lazy var keepAwakeFor1HourMenuItem = makeTimedEnableMenuItem(
        title: "Keep Awake for 1 Hour",
        minutes: 60
    )

    private lazy var keepAwakeFor2HoursMenuItem = makeTimedEnableMenuItem(
        title: "Keep Awake for 2 Hours",
        minutes: 120
    )

    private lazy var keepAwakeForMinutesMenuItem = makeMenuItem(
        title: "Keep Awake for Minutes...",
        action: #selector(promptForTimedEnable(_:))
    )

    private let timedStatusMenuItem: NSMenuItem = {
        let item = NSMenuItem(title: "Timed mode: Off", action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }()

    private lazy var launchAtLoginMenuItem = makeMenuItem(
        title: "Launch at Login",
        action: #selector(toggleLaunchAtLogin(_:))
    )

    private lazy var quitMenuItem = makeMenuItem(
        title: "Quit",
        action: #selector(quit(_:)),
        keyEquivalent: "q"
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureMenu()
        configureStatusItem()
        applyEnabledState(true, shouldPresentErrors: true, timedDuration: nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        cancelTimedDisable()
        sleepAssertionController.disable()
    }

    func menuWillOpen(_ menu: NSMenu) {
        updateMenuState()
    }

    @objc
    private func enableStayAwake(_ sender: Any?) {
        applyEnabledState(true, shouldPresentErrors: true, timedDuration: nil)
    }

    @objc
    private func disableStayAwake(_ sender: Any?) {
        applyEnabledState(false, shouldPresentErrors: false, timedDuration: nil)
    }

    @objc
    private func promptForTimedEnable(_ sender: Any?) {
        DispatchQueue.main.async { [weak self] in
            self?.beginTimedEnablePrompt()
        }
    }

    @objc
    private func enableStayAwakeForPresetDuration(_ sender: NSMenuItem) {
        let minutes = sender.tag
        guard minutes > 0 else {
            return
        }

        applyEnabledState(
            true,
            shouldPresentErrors: true,
            timedDuration: TimeInterval(minutes * 60)
        )
    }

    @objc
    private func toggleLaunchAtLogin(_ sender: Any?) {
        let currentStatus = launchAtLoginController.currentStatus()
        let shouldEnable = currentStatus != .enabled

        do {
            _ = try launchAtLoginController.setEnabled(shouldEnable)
            updateMenuState()
        } catch {
            presentAlert(for: error)
            updateMenuState()
        }
    }

    @objc
    private func quit(_ sender: Any?) {
        NSApp.terminate(nil)
    }

    private func configureMenu() {
        menu.autoenablesItems = false
        menu.delegate = self
        menu.addItem(onMenuItem)
        menu.addItem(offMenuItem)
        menu.addItem(keepAwakeFor15MinutesMenuItem)
        menu.addItem(keepAwakeFor30MinutesMenuItem)
        menu.addItem(keepAwakeFor1HourMenuItem)
        menu.addItem(keepAwakeFor2HoursMenuItem)
        menu.addItem(keepAwakeForMinutesMenuItem)
        menu.addItem(timedStatusMenuItem)
        menu.addItem(.separator())
        menu.addItem(launchAtLoginMenuItem)
        menu.addItem(.separator())
        menu.addItem(quitMenuItem)
        statusItem.menu = menu
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else {
            return
        }

        button.imagePosition = .imageOnly
        updateMenuState()
    }

    private func applyEnabledState(_ isEnabled: Bool, shouldPresentErrors: Bool, timedDuration: TimeInterval?) {
        do {
            try sleepAssertionController.setEnabled(isEnabled)

            if isEnabled {
                if let timedDuration {
                    startTimedDisable(after: timedDuration)
                } else {
                    cancelTimedDisable()
                }
            } else {
                cancelTimedDisable()
            }
        } catch {
            if shouldPresentErrors {
                presentAlert(for: error)
            }
        }

        updateMenuState()
    }

    private func updateMenuState() {
        let isEnabled = sleepAssertionController.isEnabled
        let timedModeIsActive = timedExpiryDate != nil

        onMenuItem.state = isEnabled ? .on : .off
        offMenuItem.state = isEnabled ? .off : .on
        keepAwakeForMinutesMenuItem.state = timedModeIsActive ? .on : .off
        timedStatusMenuItem.title = makeTimedStatusTitle()
        updateLaunchAtLoginMenuItem()

        if let button = statusItem.button {
            if let image = makeStatusImage(isEnabled: isEnabled) {
                button.image = image
                button.title = ""
            } else {
                button.image = nil
                button.title = isEnabled ? "On" : "Off"
            }

            button.toolTip = makeStatusTooltip(isEnabled: isEnabled)
        }
    }

    private func makeMenuItem(
        title: String,
        action: Selector,
        keyEquivalent: String = ""
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: keyEquivalent)
        item.target = self
        return item
    }

    private func makeTimedEnableMenuItem(title: String, minutes: Int) -> NSMenuItem {
        let item = makeMenuItem(
            title: title,
            action: #selector(enableStayAwakeForPresetDuration(_:))
        )
        item.tag = minutes
        return item
    }

    private func makeStatusImage(isEnabled: Bool) -> NSImage? {
        StatusIconFactory.makeStatusImage(isEnabled: isEnabled)
    }

    private func makeStatusTooltip(isEnabled: Bool) -> String {
        guard isEnabled else {
            return "StayAwake is Off"
        }

        if let timedExpiryDate {
            return "StayAwake is On (\(remainingTimeDescription(until: timedExpiryDate)))"
        }

        return "StayAwake is On"
    }

    private func updateLaunchAtLoginMenuItem() {
        switch launchAtLoginController.currentStatus() {
        case .enabled:
            launchAtLoginMenuItem.state = .on
            launchAtLoginMenuItem.isEnabled = true
            launchAtLoginMenuItem.toolTip = "StayAwake will launch automatically when you log in."
        case .disabled:
            launchAtLoginMenuItem.state = .off
            launchAtLoginMenuItem.isEnabled = true
            launchAtLoginMenuItem.toolTip = "Turn on launch at login."
        case .notFound:
            launchAtLoginMenuItem.state = .off
            launchAtLoginMenuItem.isEnabled = true
            launchAtLoginMenuItem.toolTip = "The app bundle path could not be determined."
        }
    }

    private func startTimedDisable(after duration: TimeInterval) {
        cancelTimedDisable()

        let expiryDate = Date().addingTimeInterval(duration)
        timedExpiryDate = expiryDate
        autoDisableTimer = Timer.scheduledTimer(
            timeInterval: duration,
            target: self,
            selector: #selector(handleTimedDisable(_:)),
            userInfo: nil,
            repeats: false
        )
    }

    private func cancelTimedDisable() {
        autoDisableTimer?.invalidate()
        autoDisableTimer = nil
        timedExpiryDate = nil
    }

    @objc
    private func handleTimedDisable(_ timer: Timer) {
        sleepAssertionController.disable()
        cancelTimedDisable()
        updateMenuState()
    }

    private func makeTimedStatusTitle() -> String {
        guard let timedExpiryDate else {
            return "Timed mode: Off"
        }

        return "Timed mode: \(remainingTimeDescription(until: timedExpiryDate))"
    }

    private func remainingTimeDescription(until expiryDate: Date) -> String {
        let remainingSeconds = max(0, Int(expiryDate.timeIntervalSinceNow.rounded(.up)))
        let remainingMinutes = max(1, Int(ceil(Double(remainingSeconds) / 60.0)))
        return "\(remainingMinutes) minute\(remainingMinutes == 1 ? "" : "s") remaining"
    }

    private func promptForMinutes() -> TimeInterval? {
        while true {
            NSApp.activate(ignoringOtherApps: true)

            let textField = NSTextField(frame: NSRect(x: 0, y: 0, width: 220, height: 24))
            textField.placeholderString = "Minutes"
            textField.stringValue = "30"

            let alert = makeAlert(
                style: .informational,
                messageText: "Keep Awake for Minutes",
                informativeText: "Enter how many minutes the Mac should stay awake."
            )
            alert.accessoryView = textField
            alert.addButton(withTitle: "Start")
            alert.addButton(withTitle: "Cancel")

            let response = alert.runModal()
            guard response == .alertFirstButtonReturn else {
                return nil
            }

            let rawValue = textField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if let minutes = Int(rawValue), minutes > 0 {
                return TimeInterval(minutes * 60)
            }

            presentInfoAlert(
                messageText: "Invalid Minutes",
                informativeText: "Please enter a whole number greater than 0."
            )
        }
    }

    private func beginTimedEnablePrompt() {
        guard let minutes = promptForMinutes() else {
            return
        }

        applyEnabledState(true, shouldPresentErrors: true, timedDuration: minutes)
    }

    private func presentAlert(for error: Error) {
        NSApp.activate(ignoringOtherApps: true)

        let alert = makeAlert(
            style: .warning,
            messageText: "StayAwake",
            informativeText: error.localizedDescription
        )
        alert.runModal()
    }

    private func presentInfoAlert(messageText: String, informativeText: String) {
        NSApp.activate(ignoringOtherApps: true)

        let alert = makeAlert(
            style: .informational,
            messageText: messageText,
            informativeText: informativeText
        )
        alert.runModal()
    }

    private func makeAlert(
        style: NSAlert.Style,
        messageText: String,
        informativeText: String
    ) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = messageText
        alert.informativeText = informativeText
        alert.alertStyle = style
        return alert
    }
}
