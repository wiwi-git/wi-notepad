# 05: 나머지 15개 언어 색칠하기

Status: resolved
Blocked by: 04
Spec: ../spec.md (이야기 34, "코드 블록"의 언어 표)

**What to build:** 스펙의 언어 표에 있는 나머지 언어도 코드 블록에 이름이나 줄임말을 적으면 알맞게 색칠된다.

- [x] Kotlin, JavaScript, TypeScript, SQL, Python, Bash, JSON, HTML, CSS, Swift, Rust, Go, C, C++, C#을 지원한다
- [x] 표에 있는 줄임말을 모두 알아보고 대소문자를 구분하지 않는다
- [x] 언어마다 다른 문자열과 주석 모양을 처리한다. 예: SQL `--`, Python `#`과 세 겹 따옴표, JavaScript 백틱 문자열, HTML `<!-- -->`
- [x] SQL 키워드는 대소문자 어느 쪽이든 색칠한다
- [x] HTML은 태그와 속성, CSS는 속성 이름, JSON은 키를 구분한다
- [x] 문자열과 주석 안의 키워드는 색칠되지 않는다
- [x] 언어마다 자동 테스트가 있다

## Comments

- SQL은 표준 문법을 따른다. MySQL에서만 쓰는 `'It\'s'`는 문자열이 뒤로 번져 보일 수 있다.
