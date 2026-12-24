extension LexicalRules {
    static let unknown = LexicalRules("", quotes: [Quote("\""), Quote("'")])
        // don't 의 작은따옴표를 문자열 시작으로 보지 않는다.
        .with { $0.wordParts = [.ascii("'")] }

    static let java = LexicalRules("""
        abstract assert boolean break byte case catch char class const continue default do double else enum exports \
        extends false final finally float for goto if implements import instanceof int interface long module native new \
        null package permits private protected public record requires return sealed short static strictfp \
        super switch synchronized this throw throws transient true try var void volatile while yield
        """, quotes: [Quote("\"\"\"", multiline: true), Quote("\""), Quote("'")]
    ).withSlashComments().with { $0.wordStarts = [.ascii("$")] }

    static let kotlin = LexicalRules("""
        abstract actual annotation as break by catch class companion const constructor continue crossinline data do \
        else enum expect external false final finally for fun get if import in infix init inline inner interface \
        internal is lateinit noinline null object open operator out override package private protected public reified \
        return sealed set super suspend tailrec this throw true try typealias val value var vararg when where while
        """, quotes: [Quote("\"\"\"", escape: .none, multiline: true), Quote("\""), Quote("'")]
    ).withSlashComments(nested: true)

    private static let javaScriptKeywords = """
        as async await break case catch class const continue debugger default delete do else export extends false \
        finally for from function get if import in instanceof let new null of return set static super switch this throw \
        true try typeof undefined var void while with yield
        """

    static let javaScript = LexicalRules(
        javaScriptKeywords,
        quotes: [Quote("`", multiline: true), Quote("\""), Quote("'")]
    ).withSlashComments().with {
        $0.wordStarts = [.ascii("$")]
        $0.hasRegexLiterals = true
    }

    static let typeScript = javaScript.with {
        $0.keywords.formUnion("""
            abstract any asserts bigint boolean declare enum implements infer interface is keyof module namespace never \
            number object override private protected public readonly satisfies string symbol type unique unknown
            """.split(separator: " ").map(String.init))
    }

    static let sql = LexicalRules("""
        add all alter and any as asc auto_increment begin between bigint boolean by cascade case cast char check column \
        commit constraint create cross current_date current_timestamp database date datetime decimal default delete desc \
        distinct drop else end escape except exists explain false fetch first float for foreign from full function grant \
        group having if in index inner insert int integer intersect interval into is join key last lateral left like \
        limit natural not null nulls numeric offset on or order outer over partition primary procedure recursive \
        references replace returning revoke right rollback row rows select set smallint table temporary text then time \
        timestamp to transaction trigger true truncate union unique update using values varchar view when where window \
        with
        """, quotes: [Quote("'", escape: .doubled, multiline: true), Quote("\"", escape: .doubled), Quote("`", escape: .none)]
    ).withSlashComments().with {
        $0.lineComments = [Array("--".utf16)]
        $0.ignoresCase = true
    }

    static let python = LexicalRules("""
        False None True and as assert async await break case class continue def del elif else except finally for from \
        global if import in is lambda match nonlocal not or pass raise return self try while with yield
        """, quotes: [
            Quote("\"\"\"", multiline: true), Quote("'''", multiline: true), Quote("\""), Quote("'"),
        ]
    ).with { $0.lineComments = [[.ascii("#")]] }

    static let bash = LexicalRules("""
        break case cd continue declare do done echo elif else esac eval exec exit export false fi for function if in \
        local read readonly return select set shift source test then time trap true unset until while
        """, quotes: [
            Quote("$'", "'", multiline: true), Quote("\"", multiline: true), Quote("'", escape: .none, multiline: true),
        ]
    ).with {
        $0.lineComments = [[.ascii("#")]]
        $0.lineCommentNeedsSpaceBefore = true
        $0.wordParts = [.ascii("-")]
        $0.escapesOutsideQuotes = true
        $0.hasHeredocs = true
    }

    static let swift = LexicalRules("""
        Any Self actor any as associatedtype async await borrowing break case catch class consuming continue convenience \
        default defer deinit didSet do dynamic else enum extension fallthrough false fileprivate final for func get guard \
        if import in indirect infix init inout internal is isolated lazy let macro mutating nil nonisolated nonmutating \
        open operator optional override package postfix precedencegroup prefix private protocol public repeat required \
        rethrows return self set some static struct subscript super switch throw throws true try typealias unowned var \
        weak where while willSet
        """, quotes: [
            Quote("#\"\"\"", "\"\"\"#", escape: .none, multiline: true), Quote("#\"", "\"#", escape: .none),
            Quote("\"\"\"", multiline: true), Quote("\""),
        ]
    ).withSlashComments(nested: true)

    static let rust = LexicalRules("""
        Self as async await bool break char const continue crate dyn else enum extern f32 f64 false fn for i128 i16 i32 \
        i64 i8 if impl in isize let loop match mod move mut pub ref return self static str struct super trait true type \
        u128 u16 u32 u64 u8 union unsafe use usize where while
        """, quotes: [
            Quote("\"", multiline: true), Quote("'", singleCharacter: true),
        ]
    ).withSlashComments(nested: true).with { $0.rawStringPrefixes = ["r", "br", "cr"].map { Array($0.utf16) } }

    static let go = LexicalRules("""
        any bool break byte case chan complex128 complex64 const continue default defer else error fallthrough false \
        float32 float64 for func go goto if import int int16 int32 int64 int8 interface iota map nil package range \
        return rune select string struct switch true type uint uint16 uint32 uint64 uint8 uintptr var
        """, quotes: [Quote("`", escape: .none, multiline: true), Quote("\""), Quote("'")]
    ).withSlashComments()

    static let c = LexicalRules("""
        #define #elif #else #endif #error #if #ifdef #ifndef #include #line #pragma #undef \
        _Alignas _Alignof _Atomic _Bool _Generic _Noreturn _Static_assert _Thread_local alignas alignof auto bool break \
        case char const constexpr continue default do double else enum extern false float for goto if inline int long \
        nullptr register restrict return short signed sizeof static static_assert struct switch thread_local true typedef \
        typeof union unsigned void volatile while NULL
        """, quotes: [Quote("\""), Quote("'")]
    ).withSlashComments().with {
        $0.wordStarts = [.ascii("#")]
        $0.digitSeparator = .ascii("'")
    }

    static let cpp = c.with {
        $0.keywords.formUnion("""
            and catch char16_t char32_t char8_t class co_await co_return co_yield concept const_cast consteval constinit \
            decltype delete dynamic_cast explicit export final friend import module mutable namespace new noexcept not \
            operator or override private protected public reinterpret_cast requires static_cast template this throw try \
            typeid typename using virtual wchar_t xor
            """.split(separator: " ").map(String.init))
        $0.quotes.insert(Quote("R\"(", ")\"", escape: .none, multiline: true), at: 0)
    }

    static let cSharp = LexicalRules("""
        #else #endif #endregion #if #nullable #region \
        abstract as async await base bool break byte case catch char checked class const continue decimal default \
        delegate do double dynamic else enum event explicit extern false finally fixed float for foreach get goto if \
        implicit in init int interface internal is lock long nameof namespace new null object operator out override \
        params partial private protected public readonly record ref required return sbyte sealed set short sizeof \
        stackalloc static string struct switch this throw true try typeof uint ulong unchecked unsafe ushort using var \
        virtual void volatile when where while with yield
        """, quotes: [
            Quote("$$\"\"\"", "\"\"\"", escape: .none, multiline: true),
            Quote("$\"\"\"", "\"\"\"", escape: .none, multiline: true),
            Quote("\"\"\"", escape: .none, multiline: true),
            Quote("$@\"", "\"", escape: .doubled, multiline: true), Quote("@$\"", "\"", escape: .doubled, multiline: true),
            Quote("@\"", "\"", escape: .doubled, multiline: true), Quote("$\"", "\""), Quote("\""), Quote("'"),
        ]
    ).withSlashComments().with { $0.wordStarts = [.ascii("#")] }
}
