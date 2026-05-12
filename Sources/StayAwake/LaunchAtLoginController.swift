import Foundation

enum LaunchAtLoginStatus {
    case disabled
    case enabled
    case notFound
}

enum LaunchAtLoginError: LocalizedError {
    case appBundleNotFound
    case launchAgentsDirectoryUnavailable

    var errorDescription: String? {
        switch self {
        case .appBundleNotFound:
            "The app bundle could not be found."
        case .launchAgentsDirectoryUnavailable:
            "The LaunchAgents directory could not be prepared."
        }
    }
}

@MainActor
final class LaunchAtLoginController {
    private let fileManager = FileManager.default

    func currentStatus() -> LaunchAtLoginStatus {
        guard let configuration = makeConfiguration() else {
            return .notFound
        }

        guard fileManager.fileExists(atPath: configuration.plistURL.path) else {
            return .disabled
        }

        guard let savedPath = savedAppPath(from: configuration.plistURL) else {
            return .enabled
        }

        return savedPath == configuration.appURL.path ? .enabled : .disabled
    }

    @discardableResult
    func setEnabled(_ isEnabled: Bool) throws -> LaunchAtLoginStatus {
        guard let configuration = makeConfiguration() else {
            throw LaunchAtLoginError.appBundleNotFound
        }

        if isEnabled {
            try enable(with: configuration)
        } else {
            try disable(with: configuration)
        }

        return currentStatus()
    }

    private func enable(with configuration: LaunchAgentConfiguration) throws {
        let launchAgentsDirectory = configuration.plistURL.deletingLastPathComponent()

        do {
            try fileManager.createDirectory(
                at: launchAgentsDirectory,
                withIntermediateDirectories: true
            )
        } catch {
            throw LaunchAtLoginError.launchAgentsDirectoryUnavailable
        }

        let propertyList = configuration.propertyList
        let data = try PropertyListSerialization.data(
            fromPropertyList: propertyList,
            format: .xml,
            options: 0
        )

        try data.write(to: configuration.plistURL, options: .atomic)
    }

    private func disable(with configuration: LaunchAgentConfiguration) throws {
        guard fileManager.fileExists(atPath: configuration.plistURL.path) else {
            return
        }

        try fileManager.removeItem(at: configuration.plistURL)
    }

    private func makeConfiguration() -> LaunchAgentConfiguration? {
        let bundleURL = Bundle.main.bundleURL.resolvingSymlinksInPath()
        guard bundleURL.pathExtension == "app" else {
            return nil
        }

        let bundleIdentifier = Bundle.main.bundleIdentifier ?? "com.codex.stayawake"
        let launchAgentLabel = "\(bundleIdentifier).launch-at-login"
        let launchAgentsDirectory = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("LaunchAgents", isDirectory: true)
        let plistURL = launchAgentsDirectory.appendingPathComponent("\(launchAgentLabel).plist")

        return LaunchAgentConfiguration(
            label: launchAgentLabel,
            appURL: bundleURL,
            plistURL: plistURL
        )
    }

    private func savedAppPath(from plistURL: URL) -> String? {
        guard
            let data = try? Data(contentsOf: plistURL),
            let propertyList = try? PropertyListSerialization.propertyList(from: data, format: nil),
            let dictionary = propertyList as? [String: Any],
            let programArguments = dictionary["ProgramArguments"] as? [String],
            programArguments.count >= 2
        else {
            return nil
        }

        return programArguments[1]
    }
}

private struct LaunchAgentConfiguration {
    let label: String
    let appURL: URL
    let plistURL: URL

    var propertyList: [String: Any] {
        [
            "Label": label,
            "ProgramArguments": [
                "/usr/bin/open",
                appURL.path,
            ],
            "RunAtLoad": true,
            "ProcessType": "Interactive",
            "LimitLoadToSessionType": [
                "Aqua",
            ],
        ]
    }
}
