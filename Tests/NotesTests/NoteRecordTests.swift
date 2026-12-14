import CloudKit
import Core
import XCTest
@testable import Notes

final class NoteRecordTests: XCTestCase {
    func testDeployedFieldsRoundTrip() throws {
        let note = Note(classId: "biology", userId: "student", title: "Cells", content: "Review",
                        linkedNoteIds: ["a", "ab"], tags: ["a,b", "DNA 🧬", "quoted \"term\""])
        let record = try note.toCKRecord()
        XCTAssertTrue(record["linkedNotesIds"] is String)
        XCTAssertTrue(record["tags"] is String)
        XCTAssertNil(record["linkedNoteIds"])
        let restored = try XCTUnwrap(Note.fromCKRecord(record))
        XCTAssertEqual(restored.linkedNoteIds, note.linkedNoteIds)
        XCTAssertEqual(restored.tags, note.tags)
    }

    func testEmptyListsOverrideLegacyFields() throws {
        let record = try Note(classId: "c", userId: "u", title: "t", content: "x").toCKRecord()
        record["linkedNoteIds"] = ["old"] as NSArray
        XCTAssertEqual(record["linkedNotesIds"] as? String, "[]")
        XCTAssertEqual(record["tags"] as? String, "[]")
        XCTAssertEqual(Note.fromCKRecord(record)?.linkedNoteIds, [])
        record["linkedNotesIds"] = nil
        record["tags"] = "biology"
        XCTAssertEqual(Note.fromCKRecord(record)?.linkedNoteIds, ["old"])
        XCTAssertEqual(Note.fromCKRecord(record)?.tags, ["biology"])
    }
}
