# Elixir

> **한 줄 요약**: Elixir는 **아주 가벼운 프로세스 수십만 개**가 서로 메시지를 주고받게 하는 함수형 언어다. 하나가 죽어도 나머지는 돌고, 감독자가 다시 살린다. 전화 교환기를 위해 만든 Erlang의 바탕 위에서 돈다.

> 이 문서의 예시는 돌려 볼 곳이 없어 **실행하지 못했다.** 주석의 결과는 공식 문서의 설명을 보고 적은 것이다.

## 어디에 쓰는가
채팅, 알림, 실시간 화면처럼 연결이 많고 오래 이어지는 서비스에 쓴다. 웹은 Phoenix로 만들고, 그 안의 LiveView는 JavaScript를 조금만 쓰고도 실시간 화면을 만들게 해 준다. 무거운 계산 자체에는 알맞지 않다. 확인일의 최신은 1.20이다.

## 핵심 문법

### 1. 값은 바뀌지 않는다
```elixir
list = [1, 2, 3]
new = [0 | list]              # 앞에 붙인 새 목록
IO.inspect(list)              # [1, 2, 3]
IO.inspect(new)               # [0, 1, 2, 3]

order = %{id: 7, status: :paid}
IO.inspect(%{order | status: :canceled}.status)      # :canceled
IO.inspect(order.status)                              # :paid
```

`:paid`처럼 앞에 `:`이 붙은 것은 아톰, 곧 이름 자체가 값인 것이다.

### 2. `=`는 넣기가 아니라 맞추기다
```elixir
{:ok, name} = {:ok, "민수"}
IO.puts(name)                 # 민수

defmodule Pay do
  def run(balance, price) when balance >= price, do: {:ok, balance - price}
  def run(_, _), do: {:error, :not_enough}
end

case Pay.run(10, 30) do
  {:ok, left} -> IO.puts("남은 돈 #{left}")
  {:error, reason} -> IO.puts("실패 #{reason}")      # 실패 not_enough
end
```

왼쪽의 모양과 맞으면 변수에 담고, 맞지 않으면 오류다. 성공과 실패를 `{:ok, 값}`, `{:error, 까닭}`으로 돌려주는 것이 약속이다. 같은 이름의 함수를 모양과 조건별로 여러 개 적으면 위에서부터 맞춰 본다.

### 3. 파이프
```elixir
[{"민수", 100}, {"지영", 300}, {"민수", 200}]
|> Enum.filter(fn {_, price} -> price >= 200 end)
|> Enum.map(fn {name, _} -> name end)
|> IO.inspect()               # ["지영", "민수"]
```

앞의 결과가 다음 함수의 **첫 인자**로 들어간다. 안쪽부터 읽지 않고 위에서 아래로 읽는다.

### 4. 프로세스와 메시지
```elixir
parent = self()
spawn(fn -> send(parent, {:done, 1 + 2}) end)

receive do
  {:done, n} -> IO.puts(n)    # 3
after
  1000 -> IO.puts("늦는다")
end
```

여기의 프로세스는 운영체제의 것이 아니라 실행 환경이 만든 아주 가벼운 것이다. **메모리를 나눠 쓰지 않고** 메시지로만 이야기한다. 그래서 잠금 없이도 값이 꼬이지 않는다. 대신 한 프로세스에 메시지가 몰리면 그 우편함이 병목이 된다.

### 5. 죽게 두고 다시 살린다
```elixir
defmodule Counter do
  use GenServer
  def start_link(_), do: GenServer.start_link(__MODULE__, 0, name: __MODULE__)
  def add, do: GenServer.call(__MODULE__, :add)

  @impl true
  def init(n), do: {:ok, n}

  @impl true
  def handle_call(:add, _from, n), do: {:reply, n + 1, n + 1}
end

Supervisor.start_link([Counter], strategy: :one_for_one)
IO.inspect(Counter.add())     # 1
IO.inspect(Counter.add())     # 2
```

```mermaid
flowchart TD
    S[감독자] --> A[주문 1의 프로세스]
    S --> B[주문 2의 프로세스: 죽음]
    S --> C[주문 3의 프로세스]
    B -. 새로 띄움 .-> B2[깨끗한 상태로 다시]
```

예상한 실패는 `{:error, ...}`로 다루고, **예상하지 못한 것**은 억지로 붙잡지 않고 그 프로세스만 죽게 둔다. 감독자가 깨끗한 상태로 다시 띄운다. 다시 뜨면 들고 있던 값은 사라지므로 잃으면 안 되는 것은 DB에 둔다.

## 다른 언어와 견주기
| | Elixir | Go | Java |
|---|---|---|---|
| 동시에 하는 단위 | 프로세스 | 고루틴 | 스레드, 가상 스레드 |
| 주고받기 | 메시지 | 채널, 함께 쓰는 메모리 | 함께 쓰는 메모리와 잠금 |
| 하나가 처리 못 한 오류로 죽으면 | 연결(link)하지 않았다면 그것만 죽는다. 감독자 아래에 두었다면 다시 살린다 | `panic`이면 프로그램이 끝난다 | 그 스레드만 끝난다. 살리는 일은 직접 한다 |

## 실무에서 자주 하는 실수
- **모든 것을 GenServer로 만든다.** 상태가 없으면 그냥 함수다. 하나로 모으면 모두가 줄을 선다.
- **"죽게 두라"를 오류 처리를 하지 말라는 뜻으로 읽는다.** 입력이 틀렸다고 사용자에게 알리는 일은 여전히 해야 한다.
- **바깥의 글을 아톰으로 바꾼다.** 아톰은 보통 치워지지 않아 쌓이면 전체가 죽는다. `String.to_existing_atom`을 쓰거나 글자로 둔다.
- **목록의 길이를 자꾸 센다.** 목록은 이어진 고리라 끝까지 따라가야 한다.

## 스스로 확인할 질문
1. 두 프로세스가 같은 숫자를 늘려야 한다. 잠금 없이 어떻게 하는가?
2. 감독자가 다시 살려도 곧바로 또 죽는다. 어떻게 되는가?
3. 우리 팀은 Java만 쓴다. 채팅 기능 때문에 Elixir를 들여야 하는가?

<details>
<summary>해설 보기</summary>

1. 숫자를 가진 프로세스 하나를 두고 둘 다 메시지로 부탁한다. 그 프로세스가 하나씩 처리한다.
2. 정해진 시간 안에 너무 자주 죽으면 감독자도 포기하고 자기 위의 감독자에게 넘긴다. 다시 띄우기로 풀리지 않는 문제(잘못된 설정, 끊긴 DB)는 사람이 고쳐야 한다.
3. 꼭 그렇지는 않다. Java로도 할 수 있고, 새 언어에는 배우기, 배포, 사람 구하기의 값이 있다. 연결 수와 요구를 먼저 재고, 그래도 이득이 크면 작은 범위에서 견준다.

</details>

## 이어서 읽기
- [실시간 통신](../Network/실시간%20통신.md)
- [프로세스와 스레드](../OS/프로세스와%20스레드.md)
- [언어 고르기](언어%20고르기.md)

## Reference
확인 날짜: 2026-12-27
- [Elixir](https://elixir-lang.org/)
- [Elixir - 패턴 매칭](https://elixir.hexdocs.pm/pattern-matching.html)
- [Elixir - 프로세스](https://elixir.hexdocs.pm/processes.html)
- [Elixir - 감독자](https://elixir.hexdocs.pm/supervisor-and-application.html)
