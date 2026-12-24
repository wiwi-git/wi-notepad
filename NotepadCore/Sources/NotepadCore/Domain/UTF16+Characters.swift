import Foundation

typealias CodeUnit = UInt16

extension CodeUnit {
    static let lineFeed: CodeUnit = 0x0A
    static let carriageReturn: CodeUnit = 0x0D
    static let backtick = ascii("`")

    static func ascii(_ character: Unicode.Scalar) -> CodeUnit { CodeUnit(character.value) }

    var isLineBreak: Bool { self == .lineFeed || self == .carriageReturn }
    var isSpace: Bool { self == 0x20 || self == 0x09 || isLineBreak }
    var isDigit: Bool { (0x30...0x39).contains(self) }
    var isLetter: Bool { (0x41...0x5A).contains(self) || (0x61...0x7A).contains(self) }
    var isHexDigit: Bool { isDigit || (0x41...0x46).contains(self) || (0x61...0x66).contains(self) }
    /// 이름에 쓰는 글자. 한글처럼 ASCII가 아닌 글자도 이름으로 본다.
    var isWord: Bool { isLetter || isDigit || self == .ascii("_") || self >= 0x80 }
}

extension String {
    /// 화면의 글 위치(NSRange)와 같은 단위로 빠르게 훑기 위한 배열.
    var codeUnits: [CodeUnit] {
        let bridged = self as NSString
        guard bridged.length > 0 else { return [] }
        return [CodeUnit](unsafeUninitializedCapacity: bridged.length) { buffer, count in
            bridged.getCharacters(buffer.baseAddress!, range: NSRange(location: 0, length: bridged.length))
            count = bridged.length
        }
    }
}

extension [CodeUnit] {
    func matches(_ other: [CodeUnit], at index: Int, before end: Int) -> Bool {
        guard index + other.count <= end else { return false }
        return other.indices.allSatisfy { self[index + $0] == other[$0] }
    }

    func string(_ range: Range<Int>) -> String {
        String(decoding: self[range], as: UTF16.self)
    }

    func endOfLine(from index: Int, before end: Int) -> Int {
        var index = index
        while index < end, !self[index].isLineBreak { index += 1 }
        return index
    }

    func skippingSpaces(from index: Int, before end: Int) -> Int {
        var index = index
        while index < end, self[index].isSpace { index += 1 }
        return index
    }
}
