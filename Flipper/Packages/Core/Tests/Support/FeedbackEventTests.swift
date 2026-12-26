import XCTest
@testable import Core

class FeedbackEventTests: XCTestCase {
    typealias JSON = [String: Any]

    struct Item {
        let header: JSON
        let payload: Data

        var json: JSON {
            get throws { try parse(payload) }
        }
    }

    let special = "\"Quotes\", back\\slash,\r\n\ttab, 🐬 and {\"a\": 1}"

    func testEnvelope() throws {
        let event = makeEvent()
        let (header, items) = try decode(event.encode())

        let id = event.id.uuidString
            .lowercased()
            .replacingOccurrences(of: "-", with: "")

        XCTAssertEqual(header["event_id"] as? String, id)
        XCTAssertNotNil(header["sent_at"] as? String)

        XCTAssertEqual(
            items.map { $0.header["type"] as? String },
            ["event", "user_report"])

        let report = try items[0].json
        XCTAssertEqual(report["event_id"] as? String, id)
        XCTAssertEqual(report["level"] as? String, "info")
        XCTAssertEqual((report["tags"] as? JSON)?["os"] as? String, "iOS 26")
        XCTAssertNotNil(report["timestamp"] as? Double)
        XCTAssertNotNil(report["release"] as? String)
        XCTAssertNotNil(report["environment"] as? String)
        XCTAssertNotNil((report["user"] as? JSON)?["id"] as? String)

        XCTAssertEqual(try items[1].json["event_id"] as? String, id)
    }

    func testSpecialCharacters() throws {
        let event = makeEvent(subject: special, message: special)
        let (_, items) = try decode(event.encode())
        XCTAssertEqual(items.count, 2)

        let message = try items[0].json["message"] as? JSON
        XCTAssertEqual(message?["formatted"] as? String, special)

        XCTAssertEqual(try items[1].json["comments"] as? String, special)
    }

    func testAttachments() throws {
        let event = makeEvent(attachments: [
            .init(filename: "\"log\" 1.txt", content: "\nfirst\n\n🐬\n"),
            .init(filename: "2.txt", content: "")
        ])
        let (_, items) = try decode(event.encode())

        XCTAssertEqual(
            items.map { $0.header["type"] as? String },
            ["event", "attachment", "attachment", "user_report"])

        XCTAssertEqual(items[1].header["filename"] as? String, "\"log\" 1.txt")
        XCTAssertEqual(
            items[1].header["attachment_type"] as? String,
            "event.attachment")
        XCTAssertEqual(items[1].payload, Data("first\n\n🐬".utf8))

        XCTAssertEqual(items[2].header["filename"] as? String, "2.txt")
        XCTAssertEqual(items[2].payload, Data())
    }
}

private extension FeedbackEventTests {
    func makeEvent(
        subject: String = "subject",
        message: String = "message",
        attachments: [Feedback.Attachment] = []
    ) -> Feedback.Event {
        .init(
            subject: subject,
            message: message,
            systemNameVersion: "iOS 26",
            attachments: attachments)
    }

    // Reads payloads by the length from the header, the way the server does
    func decode(_ envelope: Data) throws -> (header: JSON, items: [Item]) {
        var rest = envelope[...]

        func readLine() throws -> Data {
            let end = try XCTUnwrap(rest.firstIndex(of: UInt8(ascii: "\n")))
            defer { rest = rest[(end + 1)...] }
            return Data(rest[..<end])
        }

        let header = try parse(readLine())
        var items: [Item] = []

        while !rest.isEmpty {
            let header = try parse(readLine())
            let length = try XCTUnwrap(header["length"] as? Int)
            let payload = Data(rest.prefix(length))
            rest = rest.dropFirst(length)
            XCTAssertEqual(try readLine(), Data(), "wrong payload length")
            items.append(.init(header: header, payload: payload))
        }

        return (header, items)
    }
}

private func parse(_ data: Data) throws -> [String: Any] {
    let object = try JSONSerialization.jsonObject(with: data)
    return try XCTUnwrap(object as? [String: Any])
}
