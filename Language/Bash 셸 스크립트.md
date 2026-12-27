# Bash 셸 스크립트

> **한 줄 요약**: Bash는 프로그램들을 **이어 붙이는** 언어다. 서버와 CI에서 흔히 만난다. 짧은 자동화에는 최고지만, 따옴표 하나로 파일을 지울 수 있으니 안전한 틀을 외워 둔다.

## 왜 필요한가
CI 설정, Dockerfile, 배포 스크립트 안의 명령은 대부분 셸이다. AI가 만들어 주는 명령도 대부분 셸이라 **실행하기 전에 읽을 줄 알아야** 한다. 파일과 권한, 프로세스 명령은 [리눅스 기본](../OS/리눅스%20기본.md)에 있다.

## 핵심 개념

### 1. 기본 문법
```bash
name="사과"                        # = 양쪽에 빈칸이 없다
count=3
echo "$name ${count}개"            # 사과 3개
echo '$name'                       # $name
today=$(echo "2026-12-27")         # 명령의 결과를 담는다
echo "${today%%-*}년"               # 2026년
echo $((count * 2))                # 6

for f in a.txt b.log c.txt; do
  case "$f" in
    *.txt) echo "글: ${f%.txt}" ;;
    *) echo "기타: $f" ;;
  esac
done
# 글: a
# 기타: b.log
# 글: c
```

큰따옴표 안에서는 변수가 바뀌고, 작은따옴표 안에서는 적힌 그대로다.

### 2. 가장 중요한 규칙: 변수는 따옴표로 감싼다
```bash
count_args() { echo "$#"; }
file="내 문서.txt"
count_args $file                   # 2
count_args "$file"                 # 1
```

따옴표가 없으면 빈칸에서 둘로 쪼개진다. `rm $file`은 `내`와 `문서.txt`를 지우려 한다. `*`가 들어 있으면 폴더의 모든 파일 이름으로 바뀌기까지 한다.

### 3. 성공과 실패는 숫자다
프로그램은 끝날 때 숫자를 남긴다. **0이 성공**, 나머지는 실패다.

```bash
if grep -q "오류" <<< "정상 처리"; then echo "찾음"; else echo "없음"; fi      # 없음
false || echo "앞이 실패해서 실행"      # 앞이 실패해서 실행
true && echo "앞이 성공해서 실행"       # 앞이 성공해서 실행

n=5
if [[ $n -gt 3 && -n "$n" ]]; then echo "3보다 크다"; fi      # 3보다 크다
```

| 검사 | 뜻 |
|---|---|
| `-f 파일`, `-d 폴더` | 있는가 |
| `-z "$x"`, `-n "$x"` | 비었는가, 비지 않았는가 |
| `-eq`, `-gt`, `-lt` | 숫자 비교 |
| `==`, `!=` | 글자 비교. `[[ ]]`에서는 오른쪽도 `"$y"`로 감싼다. 아니면 `*`가 패턴이 된다 |

### 4. 이어 붙이기
```bash
printf '%s\n' "GET /a 200" "GET /b 500" "GET /a 200" "GET /c 500" "GET /b 500" |
  awk '$3 >= 500 {print $2}' | sort | uniq -c | sort -rn | awk '{print $2 " " $1 "번"}'
# /b 2번
# /c 1번
```

| 기호 | 하는 일 |
|---|---|
| `a \| b` | a의 출력을 b에 넣는다 |
| `> 파일`, `>> 파일` | 덮어쓰기, 이어 쓰기 |
| `2>` | 오류 출력 |
| `> 파일 2>&1` | 둘 다 한 파일로. **순서가 중요하다** |

### 5. 안전한 틀
기본 Bash는 중간에 실패해도 **그냥 다음 줄로 간다.** 스크립트는 이렇게 시작한다.

```bash
#!/usr/bin/env bash
set -euo pipefail                          # 실패하면 멈춘다, 없는 변수면 멈춘다, 파이프 중간의 실패도 본다

work=$(mktemp -d)                          # 겹치지 않는 임시 폴더
trap 'rm -rf "$work"; echo "정리함"' EXIT   # 실패해도 치운다(kill -9는 예외)

backup() {
  local src="$1" dest="${2:?저장할 곳이 필요합니다}"      # 없으면 이유를 말하고 멈춘다
  cp -- "$src" "$dest"
  echo "저장함"
}

echo "자료" > "$work/a.txt"
backup "$work/a.txt" "$work/b.txt"          # 저장함
cat "$work/b.txt"                          # 자료
# 정리함
```

`set -e`도 만능은 아니다. `if`나 `||`에 걸린 명령의 실패에는 멈추지 않는다. 중요한 단계는 결과를 직접 확인한다.

**`sh`는 Bash가 아니다.** Dockerfile의 `RUN`은 기본이 `/bin/sh`라서 `[[ ]]`, 배열, `<<<`가 안 될 수 있고, `pipefail`도 이미지에 따라 안 된다. Alpine처럼 Bash가 없는 이미지도 있다. Bash 문법이 필요하면 Bash가 있는지 보고 `SHELL ["/bin/bash", "-c"]`를 적는다.

### 6. 목록과 파일 돌기
```bash
files=("내 문서.txt" "b.txt")               # 배열
for f in "${files[@]}"; do echo "[$f]"; done
# [내 문서.txt]
# [b.txt]
echo "${#files[@]}개"                       # 2개

printf '첫째 줄\n둘째 줄\n' | while IFS= read -r line; do echo "> $line"; done
# > 첫째 줄
# > 둘째 줄
```

`for f in $(ls)`는 빈칸에서 깨진다. `for f in *.txt`나 `find ... -print0 | xargs -0`을 쓴다.

### 언제 그만둘까
100줄이 넘거나, 배열과 JSON을 많이 다루거나, 테스트가 필요해지면 [Python](Python.md)으로 옮긴다. 셸은 **풀**이지 건물이 아니다.

## 실무에서 자주 하는 실수
- **`rm -rf "$DIR/"*`에서 `DIR`이 비었다.** `/`의 모든 것을 지우려 한다. `${DIR:?}`로 막는다.
- **`cd` 실패를 확인하지 않는다.** 엉뚱한 폴더에서 다음 명령이 돈다. `cd "$d" || exit 1`.
- **인터넷의 스크립트를 바로 실행한다(`curl ... | bash`).** 받아서 읽어 본 뒤 실행한다.
- **비밀값을 명령 줄에 적는다.** 기록(`history`)과 프로세스 목록에 남는다. 터미널에서 `export TOKEN=값`을 쳐도 기록에 남는다. 권한을 좁힌 파일이나 CI의 비밀값 기능에서 읽고, 손으로 넣어야 하면 `read -rs TOKEN`을 쓴다.
- **Windows에서 저장해 줄바꿈이 CRLF다.** `\r: command not found`가 나온다. LF로 저장한다.

[ShellCheck](https://www.shellcheck.net/)는 이런 실수를 찾아 준다. CI에 넣어 둔다.

## 스스로 확인할 질문
1. `cp $src $dest`는 어떤 파일 이름에서 깨지는가?
2. `command > out.log 2>&1`과 `command 2>&1 > out.log`는 무엇이 다른가?
3. `set -e`를 켰는데 `false | true` 뒤에도 계속 간다. 왜 그런가?

<details>
<summary>해설 보기</summary>

1. 빈칸이나 `*`가 든 이름이다. 줄바꿈이 든 이름도 깨진다. `cp -- "$src" "$dest"`로 쓴다. `--`는 `-`로 시작하는 이름을 옵션으로 읽지 않게 한다.
2. 앞의 것은 둘 다 파일로 간다. 뒤의 것은 오류를 **그때의 출력(화면)** 으로 먼저 이어 놓아, 오류는 화면에 나오고 보통 출력만 파일로 간다.
3. 파이프의 결과는 기본으로 **마지막 명령**의 것이다. `set -o pipefail`을 켜면 중간의 실패도 실패가 된다.

</details>

## 이어서 읽기
- [PowerShell](PowerShell.md)
- [리눅스 기본](../OS/리눅스%20기본.md)
- [Python](Python.md)
- [CI와 CD](../Backend/CI와%20CD.md)
- [Docker](../Infra/Docker.md)

## Reference
확인 날짜: 2026-12-27 (예시는 Bash 5.2에서 실행)
- [ShellCheck - SC2086: 따옴표로 감싸기](https://www.shellcheck.net/wiki/SC2086)
- [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)
