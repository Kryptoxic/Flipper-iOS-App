import Analytics

import Foundation

#if canImport(UIKit)
import UIKit
#endif

extension Feedback {
    struct Event {
        let id: UUID
        let subject: String
        let message: String
        let systemNameVersion: String
        let attachments: [Attachment]

        init(
            subject: String,
            message: String,
            systemNameVersion: String,
            attachments: [Attachment]
        ) {
            self.id = UUID()
            self.subject = subject
            self.message = message
            self.systemNameVersion = systemNameVersion
            self.attachments = attachments
        }
    }

    struct Attachment {
        let filename: String
        let content: String
    }
}

extension Feedback.Event {
    @MainActor
    static var systemNameVersion: String {
        #if canImport(UIKit) && !os(watchOS)
        "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        #else
        "unknown"
        #endif
    }

    // TODO: Add Flipper target & version

    // Sentry envelope: every header and JSON payload takes a single line
    func encode() throws -> Data {
        var result = Data()

        result.appendLine(try encodeJSON(envelopeHeader))
        result.append(try encodeItem(type: "event", payload: eventPayload))
        for attachment in attachments {
            result.append(try encodeAttachment(attachment))
        }
        result.append(try encodeItem(type: "user_report", payload: userReport))

        return result
    }
}

private extension Feedback.Event {
    struct EnvelopeHeader: Encodable {
        let eventId: String
        let sentAt: String
    }

    struct ItemHeader: Encodable {
        let type: String
        let length: Int
        var filename: String?
        var attachmentType: String?
    }

    struct EventPayload: Encodable {
        let message: Message
        let timestamp: Double
        let release: String
        let tags: Tags
        let level: String
        let eventId: String
        let environment: String
        let user: User

        struct Message: Encodable {
            let formatted: String
        }

        struct Tags: Encodable {
            let os: String
        }

        struct User: Encodable {
            let id: String
        }
    }

    struct UserReport: Encodable {
        let eventId: String
        let comments: String
    }
}

private extension Feedback.Event {
    var environment: String {
        #if DEBUG
        return "DEBUG"
        #else
        return Bundle.isAppStoreBuild ? "App Store" : "TestFlight"
        #endif
    }

    var appBundleVersionBuild: String {
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        return "\(bundleID)@\(Bundle.releaseVersion)+\(Bundle.buildVersion)"
    }

    var envelopeHeader: EnvelopeHeader {
        .init(
            eventId: id.compactUUID,
            sentAt: Date().iso8601String)
    }

    var eventPayload: EventPayload {
        .init(
            message: .init(formatted: subject),
            timestamp: Date().timeIntervalSince1970,
            release: appBundleVersionBuild,
            tags: .init(os: systemNameVersion),
            level: "info",
            eventId: id.compactUUID,
            environment: environment,
            user: .init(id: DeviceID.uuidString))
    }

    var userReport: UserReport {
        .init(
            eventId: id.compactUUID,
            comments: message)
    }

    func encodeJSON(_ value: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return try encoder.encode(value)
    }

    func encodeItem(
        type: String,
        payload: some Encodable
    ) throws -> Data {
        let content = try encodeJSON(payload)
        let header = ItemHeader(type: type, length: content.count)

        var result = Data()
        result.appendLine(try encodeJSON(header))
        result.appendLine(content)
        return result
    }

    func encodeAttachment(_ attachment: Feedback.Attachment) throws -> Data {
        let content = Data(attachment
            .content
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .utf8)

        let header = ItemHeader(
            type: "attachment",
            length: content.count,
            filename: attachment.filename,
            attachmentType: "event.attachment")

        var result = Data()
        result.appendLine(try encodeJSON(header))
        result.appendLine(content)
        return result
    }
}

private extension Data {
    mutating func appendLine(_ line: Data) {
        append(line)
        append(UInt8(ascii: "\n"))
    }
}

private extension UUID {
    var compactUUID: String {
        uuidString.lowercased().replacingOccurrences(of: "-", with: "")
    }
}

private extension Date {
    var iso8601String: String {
        self.formatted(ISO8601FormatStyle(includingFractionalSeconds: true))
    }
}
