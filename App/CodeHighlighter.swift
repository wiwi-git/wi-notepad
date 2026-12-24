import AppKit
import NotepadCore

/// 코드 블록의 색을 화면에만 얹는다. 글 데이터와 실행 취소 기록은 건드리지 않는다.
final class CodeHighlighter {
    private let highlightCode = HighlightCode()
    private unowned let textView: MemoTextView
    private var result = HighlightCode.Result.empty

    init(textView: MemoTextView) {
        self.textView = textView
    }

    func textDidChange() {
        result = highlightCode(textView.string)
        textView.codeBlocks = result.blocks
        refreshVisibleArea()
        textView.needsDisplay = true
    }

    /// 긴 메모에서도 빠르도록 보이는 부분만 색칠한다.
    func refreshVisibleArea() {
        guard let layoutManager = textView.layoutManager else { return }
        let length = textView.textStorage?.length ?? 0
        let visible = textView.characterRange(in: textView.visibleRect).clamped(to: 0..<length)
        guard !visible.isEmpty else { return }

        layoutManager.removeTemporaryAttribute(.foregroundColor, forCharacterRange: NSRange(visible))
        for span in result.spans[firstSpan(endingAfter: visible.lowerBound)...] {
            guard span.range.lowerBound < visible.upperBound else { break }
            let range = span.range.clamped(to: visible)
            layoutManager.addTemporaryAttribute(
                .foregroundColor, value: CodeColors.color(for: span.kind), forCharacterRange: NSRange(range)
            )
        }
    }

    /// 순서대로 놓인 범위에서 이 위치 뒤에 끝나는 첫 번째를 이분 탐색으로 찾는다.
    private func firstSpan(endingAfter position: Int) -> Int {
        var low = 0
        var high = result.spans.count
        while low < high {
            let middle = (low + high) / 2
            if result.spans[middle].range.upperBound > position { high = middle } else { low = middle + 1 }
        }
        return low
    }
}
