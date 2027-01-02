# wi notepad

켜자마자 빈 창에 글을 쓰고, 서식 없는 텍스트 파일로 저장하는 맥용 메모장. macOS 15 이상.

- 이전 메모를 불러오지 않고, `⌘S`를 눌러야만 저장한다
- 옛 한글 파일(CP949)을 열 수 있고, 기존 파일의 인코딩과 줄바꿈을 유지한다
- 파일을 창에 끌어다 놓으면 메모로 연다
- RTF 파일은 서식을 뺀 글만 새 메모로 연다. 원본 파일은 바꾸지 않는다
- `⇧⌘V`로 마크다운·HTML을 꾸며진 모습으로 본다. 스크립트와 외부 접속은 막는다([이유](docs/adr/0002-network-entitlement-for-preview.md))
- `⇧⌘R`로 선택한 부분을, 선택이 없으면 커서부터 끝까지 소리 내어 읽는다. 커서 뒤에 글이 없으면 처음부터 읽는다. 맥에 설치된 한국어 음성만 쓰고 글을 외부로 보내지 않는다. 음성과 속도는 "읽어 주기" 메뉴에서 고른다. 창 아래쪽의 재생 버튼으로도 읽는다. 글을 오른쪽 클릭해 그곳부터 끝까지 읽을 수도 있다
- 백틱 세 개로 감싼 코드 블록을 언어에 맞게 색칠한다(화면에만)

## 단축키

| 키 | 동작 |
|---|---|
| `⌘N` / `⌘O` | 새 메모 / 열기 |
| `⌘S` / `⇧⌘S` | 저장 / 다른 이름으로 저장 |
| `⌘F` / `⌥⌘F` | 찾기 / 찾기 및 바꾸기 |
| `⇧⌘V` | 보기 모드 켜고 끄기 |
| `⇧⌘R` / `⌥⌘R` / `⌘.` | 선택한 부분이나 커서부터 읽어 주기 / 처음부터 읽어 주기 / 읽기 정지 |
| `⌘T` | 글꼴 바꾸기 |
| `⌘+` / `⌘-` / `⌘0` | 글자 크게 / 작게 / 기본 크기 |

## 코드 블록 언어

Java, Kotlin, JavaScript, TypeScript, SQL, Python, Bash, JSON, HTML, CSS, Swift, Rust, Go, C, C++, C#.
언어를 적지 않으면 문자열과 숫자만 구분한다.

## 구조

화면 → 유즈케이스 → 도메인 한쪽으로만 의존한다([결정 기록](docs/adr/0001-use-cases-without-appkit.md)).

- `App/`: 창, 메뉴, 설정 저장 (AppKit)
- `NotepadCore/`: 유즈케이스와 도메인. AppKit을 쓰지 않는다. RTF에서 글을 꺼내는 `RichTextFile`만 모듈을 나눠 AppKit을 쓴다

새 언어는 `LexicalRules+Languages.swift`에 규칙을 만들고 `Language.swift`에 이름을 추가한다.
Finder의 "다음으로 열기"에 확장자를 더하려면 `Config/Info.plist`의 `CFBundleTypeExtensions`에 적는다.
새 기능은 `UseCases/`에 타입을 만들고 `App/`에서 호출한다.

## 테스트와 빌드

```bash
(cd NotepadCore && swift test)
```

```bash
xcodebuild -project wi-notepad.xcodeproj -scheme wi-notepad -configuration Release -derivedDataPath build build
```

앱은 `build/Build/Products/Release/wi notepad.app`에 생긴다. 설치하려면 응용 프로그램 폴더로 복사한다.

아이콘을 바꾸려면 `tools/make-icon.swift`를 고치고 `swift tools/make-icon.swift`를 실행한다.
