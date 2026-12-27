# PowerShell

> **한 줄 요약**: PowerShell은 Windows의 기본 자동화 언어다. [Bash](Bash%20셸%20스크립트.md)는 **글자**를 넘기고 PowerShell은 **객체**를 넘긴다. 그래서 글자를 자르지 않고 이름으로 꺼낸다.

## 왜 필요한가
Windows 서버의 서비스, 예약 작업, 배포 스크립트를 다룰 때 쓴다. 옛 배치 파일(`.bat`)보다 오류 처리와 자료 다루기가 훨씬 낫다. 리눅스와 Mac에서도 돌아간다.

## 핵심 개념

### 버전부터 확인한다
| | Windows PowerShell 5.1 | PowerShell 7 |
|---|---|---|
| 실행 파일 | `powershell` | `pwsh` |
| 설치 | Windows에 들어 있다 | 따로 설치한다 |
| `&&`, `\|\|`, `? :` | 없다 | 있다 |
| 파일의 기본 인코딩 | 명령마다 다르다 | BOM 없는 UTF-8 |

아래 예시는 5.1에서도 되는 문법만 썼다.

### 1. 기본 문법
```powershell
$name = '사과'
$count = 3
"$name ${count}개"                        # 사과 3개
'$name'                                   # $name
"합계 $($count * 2)"                       # 합계 6

if ($count -gt 2) { '많음' } else { '적음' }      # 많음

$stock = @{ '사과' = 3; '배' = 0 }
$stock['사과']                             # 3
foreach ($n in 1..3) { if ($n -eq 2) { continue }; "번호 $n" }
# 번호 1
# 번호 3
```

비교는 `>`가 아니라 `-gt`다. `>`는 **파일로 쓰기**라서, `$a > 5`는 `5`라는 파일을 만든다.

| 뜻 | 연산자 |
|---|---|
| 같다, 다르다 | `-eq`, `-ne` |
| 크다, 작다 | `-gt`, `-lt` |
| 모양이 맞다 | `-like '*.log'`, `-match '정규식'` |
| 들어 있다 | `-contains`, `-in` |

글자 비교는 **대소문자를 가리지 않는다.** 가리려면 `-ceq`를 쓴다.

### 2. 객체를 넘기는 파이프
```powershell
$orders = @(
    [pscustomobject]@{ Name = '민수'; Price = 100 }
    [pscustomobject]@{ Name = '지영'; Price = 300 }
    [pscustomobject]@{ Name = '민수'; Price = 200 }
)
$orders | Where-Object { $_.Price -ge 200 } | ForEach-Object { "$($_.Name) $($_.Price)" }
# 지영 300
# 민수 200
$orders | Group-Object Name | ForEach-Object { "$($_.Name)=$(($_.Group | Measure-Object Price -Sum).Sum)" }
# 민수=300
# 지영=300
```

`$_`는 지금 지나가는 것이다. `Get-Process | Where-Object CPU -gt 100`처럼 몇 번째 칸인지 셀 필요가 없다. 무엇이 들었는지 모르면 `| Get-Member`로 본다.

`Format-Table`은 **맨 끝에서만** 쓴다. 보여 주기용으로 바뀌어 그 뒤에서는 값을 꺼낼 수 없다.

### 3. 함수와 매개변수
```powershell
function Get-Total {
    param(
        [Parameter(Mandatory)] [int[]] $Prices,
        [int] $Delivery = 0
    )
    ($Prices | Measure-Object -Sum).Sum + $Delivery
}
Get-Total -Prices 100, 200 -Delivery 50      # 350

function Test-Leak { 'a'; $x = 1; $x }
(Test-Leak).Count                            # 2
```

부를 때 괄호와 쉼표를 쓰지 않는다. `Get-Total(100, 50)`은 배열 하나를 넘긴 것이 된다. 둘째 예처럼 **담지 않은 값은 모두 결과로 나간다.** `return`만 나가는 것이 아니다.

### 4. 오류 다루기
많은 오류가 기본으로 메시지만 찍고 **다음 줄로 간다.** `catch`에도 잡히지 않는다.

```powershell
$ErrorActionPreference = 'Stop'              # 스크립트 맨 위에
try {
    Get-Item 'C:\없는\파일.txt'
} catch {
    '잡았다'                                  # 잡았다
} finally {
    '정리'                                    # 정리
}

cmd /c exit 3
"종료 코드 $LASTEXITCODE"                     # 종료 코드 3
```

`git`이나 `npm` 같은 **바깥 프로그램의 실패는 `Stop`으로도 멈추지 않는다.** `$LASTEXITCODE`를 직접 확인한다. (7에는 이것까지 멈추게 하는 설정이 있다.)

### 5. 지우기 전에 보기
바꾸는 명령에는 대개 `-WhatIf`가 있다. 실제로 하지 않고 무엇을 할지만 보여 준다.

```powershell
$old = (Get-Date).AddDays(-30)
Get-ChildItem 'D:\logs' -Filter *.log -File |
    Where-Object LastWriteTime -lt $old |
    Remove-Item -WhatIf                       # 확인한 뒤 -WhatIf를 뗀다
```

### Bash와 견주기
| Bash | PowerShell |
|---|---|
| `grep 오류 a.log` | `Select-String 오류 a.log` |
| `ls *.log` | `Get-ChildItem *.log` |
| `export A=1` | `$env:A = '1'` |
| `$?`(숫자) | `$LASTEXITCODE`. `$?`는 참/거짓이다 |
| `set -e` | `$ErrorActionPreference = 'Stop'` |

## 실무에서 자주 하는 실수
- **한글이 깨진다.** 5.1은 BOM이 없는 UTF-8 스크립트를 다른 인코딩으로 읽을 수 있다. 스크립트를 BOM 있는 UTF-8로 저장하고, 파일을 쓸 때 `-Encoding`을 적는다.
- **실행 정책을 `Unrestricted`로 바꾼다.** 필요한 범위만 연다. 실행 정책은 실수를 막는 장치이지 보안 경계는 아니다.
- **비밀번호를 스크립트에 적는다.** 자격 증명 저장소나 비밀값 도구에서 읽는다.
- **예약 작업에서 상대 경로를 쓴다.** 시작 폴더가 다르다. `$PSScriptRoot`를 기준으로 적는다.

## 스스로 확인할 질문
1. `if ($count > 5)`는 무엇을 하는가?
2. `try` 안의 명령이 실패했는데 `catch`로 가지 않았다. 왜 그런가?
3. Windows와 리눅스 서버를 함께 쓴다. 자동화를 무엇으로 쓰겠는가?

<details>
<summary>해설 보기</summary>

1. 비교하지 않고 `$count`를 `5`라는 파일에 쓴다. `-gt`로 바꾼다.
2. 멈추지 않는 종류의 오류다. `$ErrorActionPreference = 'Stop'`이나 `-ErrorAction Stop`을 준다. 바깥 프로그램이라면 `$LASTEXITCODE`를 본다.
3. 하나로 정해진 답은 없다. 양쪽에서 같은 일을 한다면 Python이나 PowerShell 7로 한 벌만 쓰고, 한쪽에만 있는 일이라면 그곳의 기본 도구를 쓴다.

</details>

## 이어서 읽기
- [Bash 셸 스크립트](Bash%20셸%20스크립트.md)
- [배치와 예약 작업](../Backend/배치와%20예약%20작업.md)

## Reference
확인 날짜: 2026-12-27 (예시는 Windows PowerShell 5.1에서 실행. 로그 지우기 예시는 실행하지 않았다)
- [PowerShell 101 - 파이프라인](https://learn.microsoft.com/en-us/powershell/scripting/learn/ps101/04-pipelines)
- [5.1과 7의 차이](https://learn.microsoft.com/en-us/powershell/scripting/whats-new/differences-from-windows-powershell)
- [비교 연산자](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_comparison_operators)
- [기본 설정 변수](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_preference_variables)
