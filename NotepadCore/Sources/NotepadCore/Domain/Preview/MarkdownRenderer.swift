import Foundation

/// 마크다운을 HTML 본문으로 바꾼다. 해석은 Foundation에 맡기고, 여기서는 해석된 구조를 태그로 옮긴다.
struct MarkdownRenderer {
    private typealias Block = PresentationIntent.IntentType

    private var html = ""
    /// 지금 열려 있는 블록. 바깥쪽이 앞이다.
    private var open: [Block] = []
    /// 지금 표 줄에 적은 칸 수. 빈 칸은 해석 결과에 나오지 않아 직접 채운다.
    private var cellCount = 0
    private var columns: [PresentationIntent.TableColumn] = []

    static func render(_ markdown: String) -> String {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .full, failurePolicy: .returnPartiallyParsedIfPossible
        )
        guard let text = try? AttributedString(markdown: markdown, options: options) else {
            return "<pre>\(markdown.htmlEscaped)</pre>"
        }
        var renderer = MarkdownRenderer()
        for run in text.runs {
            renderer.append(run, String(text[run.range].characters))
        }
        renderer.close(downTo: 0)
        return renderer.html
    }

    private mutating func append(_ run: AttributedString.Runs.Run, _ text: String) {
        let blocks = Array((run.presentationIntent?.components ?? []).reversed())
        let shared = zip(open, blocks).prefix { $0.identity == $1.identity }.count
        close(downTo: shared)
        var startsListItem = false
        for block in blocks.dropFirst(shared) {
            if case .listItem = block.kind { startsListItem = true }
            begin(block)
        }

        switch blocks.last?.kind {
        case .thematicBreak: break
        case .codeBlock(let language): html += Self.highlighted(text, language: language)
        default: html += Self.inline(run, text, startsListItem: startsListItem)
        }
    }

    // MARK: - 블록

    private mutating func begin(_ block: Block) {
        open.append(block)
        switch block.kind {
        case .paragraph: html += "<p>"
        case .header(let level): html += "<h\(level)>"
        case .orderedList: html += "<ol>"
        case .unorderedList: html += "<ul>"
        case .listItem(let ordinal): html += "<li value=\"\(ordinal)\">"
        case .codeBlock: html += "<pre><code>"
        case .blockQuote: html += "<blockquote>"
        case .thematicBreak: html += "<hr>"
        case .table(let columns):
            self.columns = columns
            html += "<table>"
        case .tableHeaderRow, .tableRow:
            cellCount = 0
            html += "<tr>"
        case .tableCell(let column):
            fillCells(upTo: column)
            html += cellTag(column)
            cellCount = column + 1
        @unknown default: html += "<div>"
        }
    }

    private mutating func close(downTo depth: Int) {
        while open.count > depth {
            let block = open.last!
            switch block.kind {
            case .paragraph: html += "</p>\n"
            case .header(let level): html += "</h\(level)>\n"
            case .orderedList: html += "</ol>\n"
            case .unorderedList: html += "</ul>\n"
            case .listItem: html += "</li>\n"
            case .codeBlock: html += "</code></pre>\n"
            case .blockQuote: html += "</blockquote>\n"
            case .thematicBreak: break
            case .table: html += "</table>\n"
            case .tableHeaderRow, .tableRow:
                fillCells(upTo: columns.count)
                html += "</tr>\n"
            case .tableCell: html += isInHeaderRow ? "</th>" : "</td>"
            @unknown default: html += "</div>"
            }
            open.removeLast()
        }
    }

    private var isInHeaderRow: Bool {
        open.contains { $0.kind == .tableHeaderRow }
    }

    private mutating func fillCells(upTo column: Int) {
        while cellCount < column {
            html += cellTag(cellCount) + (isInHeaderRow ? "</th>" : "</td>")
            cellCount += 1
        }
    }

    private func cellTag(_ column: Int) -> String {
        let name = isInHeaderRow ? "th" : "td"
        guard columns.indices.contains(column) else { return "<\(name)>" }
        return switch columns[column].alignment {
        case .center: "<\(name) style=\"text-align:center\">"
        case .right: "<\(name) style=\"text-align:right\">"
        default: "<\(name)>"
        }
    }

    // MARK: - 글자

    private static func inline(_ run: AttributedString.Runs.Run, _ text: String, startsListItem: Bool) -> String {
        let style = run.inlinePresentationIntent ?? []
        if style.contains(.inlineHTML) || style.contains(.blockHTML) { return text }
        if style.contains(.lineBreak) { return "<br>\n" }
        if style.contains(.softBreak) { return "\n" }
        if let image = run.imageURL {
            return "<img src=\"\(image.absoluteString.htmlEscaped)\" alt=\"\(text.htmlEscaped)\">"
        }

        var html = text.htmlEscaped
        if startsListItem {
            for (mark, state) in [("[ ] ", ""), ("[x] ", " checked"), ("[X] ", " checked")] where html.hasPrefix(mark) {
                html = "<input type=\"checkbox\" disabled\(state)> " + html.dropFirst(mark.count)
            }
        }
        if style.contains(.code) { html = "<code>\(html)</code>" }
        if style.contains(.strikethrough) { html = "<del>\(html)</del>" }
        if style.contains(.emphasized) { html = "<em>\(html)</em>" }
        if style.contains(.stronglyEmphasized) { html = "<strong>\(html)</strong>" }
        if let link = run.link { html = "<a href=\"\(link.absoluteString.htmlEscaped)\">\(html)</a>" }
        return html
    }

    /// 편집 화면과 같은 규칙으로 코드에 색 이름을 붙인다.
    private static func highlighted(_ code: String, language: String?) -> String {
        let units = code.codeUnits
        var html = ""
        var position = 0
        for span in Language.named(language).highlight(units, in: 0..<units.count) {
            html += units.string(position..<span.range.lowerBound).htmlEscaped
            html += "<span class=\"\(span.kind.rawValue)\">\(units.string(span.range).htmlEscaped)</span>"
            position = span.range.upperBound
        }
        return html + units.string(position..<units.count).htmlEscaped
    }
}
