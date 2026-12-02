import Foundation
import GitaSupport
import Testing

struct GitOutputTests {
    @Test func nulFieldsPreserveEmptyFieldsAndDecodeNonUTF8DisplayData() {
        #expect(GitOutput.nulFields(Data()) == [""])
        #expect(GitOutput.nulFields(Data([0, 0x61, 0, 0, 0xFF, 0])) == ["", "a", "", "�", ""])
        #expect(GitOutput.nulFields(Data([0x61, 0x62, 0x63])) == ["abc"])
    }
}
