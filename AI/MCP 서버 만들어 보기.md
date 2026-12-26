# MCP 서버 만들어 보기

> **한 줄 요약**: MCP 서버는 **한 줄짜리 JSON 요청을 받아 한 줄짜리 JSON으로 답하는 프로그램**이다. 라이브러리 없이 한 번 만들어 보면 무엇이 오가는지 보이고, 문제가 생겼을 때 어디를 볼지 안다.

MCP가 무엇이고 언제 쓰는지는 [도구 호출과 에이전트](도구%20호출과%20에이전트.md)에 있다. 여기서는 규격 `2026-07-28`의 표준 입출력(stdio) 방식을 다룬다.

## 왜 필요한가
"서버를 연결했는데 도구가 안 보인다"는 문제는 오가는 메시지를 모르면 풀기 어렵다. 원리는 단순하므로 작게 만들어 본다. **실제 서비스에는 공식 SDK를 쓴다.** 파이썬 SDK는 v2부터 이 규격을 지원하며, 함수의 타입 표시에서 입력 스키마를 만들어 준다.

## 핵심 개념

### 오가는 메시지
```mermaid
sequenceDiagram
    participant H as AI 앱
    participant S as 내 서버
    H->>S: 프로그램 실행 (자식 프로세스)
    H->>S: server/discover - 어떤 버전과 기능을 지원하나 (선택)
    S-->>H: 지원 버전, 기능
    H->>S: tools/list - 어떤 도구가 있나
    S-->>H: 이름, 설명, 입력 스키마
    H->>S: tools/call - 이 값으로 실행해 달라
    S-->>H: 결과 또는 오류
    H->>S: 입력 닫기
    S->>S: 종료
```

지켜야 할 규칙은 많지 않다.

- 메시지 하나가 **한 줄**이다. 안에 줄바꿈을 넣지 않는다.
- **stdout에는 MCP 메시지만** 쓴다. 로그는 stderr로 보낸다.
- 요청마다 `_meta`에 규격 버전과 클라이언트 기능이 들어온다. 빠졌으면 `-32602`로 거절한다.
- 서버는 **앞 요청을 기억해 기대지 않는다.** 이어지는 일이라면 번호를 주고 다음 요청에 담아 받는다.
- 입력이 닫히면 바로 끝낸다.

### 서버 전체 코드
주문 상태를 알려 주는 도구 하나를 가진 서버다. `server.py`로 저장한다.

```python
import json
import sys

VERSION = "2026-07-28"
META = "io.modelcontextprotocol/"
ORDERS = {1002: "배송 중", 1003: "결제 완료"}

TOOLS = [{
    "name": "get_order",
    "description": "주문 하나의 상태를 조회한다. 주문 번호를 알 때만 쓴다.",
    "inputSchema": {
        "type": "object",
        "properties": {"order_id": {"type": "integer", "description": "주문 번호. 예: 1002"}},
        "required": ["order_id"],
        "additionalProperties": False,
    },
}]


class RpcError(Exception):
    def __init__(self, code, message, data=None):
        super().__init__(message)
        self.error = {"code": code, "message": message, **({"data": data} if data else {})}


def text(message, is_error=False):
    return {"content": [{"type": "text", "text": message}], "isError": is_error}


def call_tool(params):
    if params.get("name") != "get_order":
        raise RpcError(-32602, f"Unknown tool: {params.get('name')}")
    order_id = (params.get("arguments") or {}).get("order_id")
    if type(order_id) is not int:                            # 모델이 준 값은 믿지 않는다
        return text("order_id는 정수여야 합니다. 예: 1002", is_error=True)
    if order_id not in ORDERS:
        return text(f"{order_id}번 주문이 없습니다. 번호를 다시 확인해 주세요.", is_error=True)
    return text(f"{order_id}번 주문: {ORDERS[order_id]}")


def handle(method, params):
    meta = params.get("_meta") or {}
    version = meta.get(META + "protocolVersion")
    if version is None or META + "clientCapabilities" not in meta:
        raise RpcError(-32602, f"Missing required _meta fields. Supported versions: {VERSION}")
    if version != VERSION:
        raise RpcError(-32022, "Unsupported protocol version",
                       {"supported": [VERSION], "requested": version})
    cache = {"ttlMs": 60_000, "cacheScope": "public"}        # 이 목록은 1분 동안 다시 써도 된다
    if method == "server/discover":
        return {"supportedVersions": [VERSION], "capabilities": {"tools": {}}, **cache}
    if method == "tools/list":
        return {"tools": TOOLS, **cache}
    if method == "tools/call":
        return call_tool(params)
    raise RpcError(-32601, f"Method not found: {method}")


def reply(line):
    try:
        request = json.loads(line)
    except ValueError:
        return {"jsonrpc": "2.0", "error": {"code": -32700, "message": "Parse error"}}
    if not isinstance(request, dict):
        return {"jsonrpc": "2.0", "error": {"code": -32600, "message": "Invalid Request"}}
    if "id" not in request:                                  # 알림에는 답하지 않는다
        return None
    answer = {"jsonrpc": "2.0", "id": request["id"]}
    try:
        result = handle(request.get("method"), request.get("params") or {})
        info = {META + "serverInfo": {"name": "order-server", "version": "0.1.0"}}
        return {**answer, "result": {"resultType": "complete", **result, "_meta": info}}
    except RpcError as e:
        return {**answer, "error": e.error}
    except Exception:                                        # 요청 하나 때문에 서버가 죽지 않게 한다
        return {**answer, "error": {"code": -32603, "message": "Internal error"}}


if __name__ == "__main__":
    sys.stdin.reconfigure(encoding="utf-8")
    sys.stdout.reconfigure(encoding="utf-8", newline="\n")
    sys.stderr.reconfigure(encoding="utf-8")
    for line in sys.stdin:                                   # 입력이 닫히면 반복이 끝나고 종료한다
        answer = reply(line)
        if answer is not None:
            print(json.dumps(answer, ensure_ascii=False), flush=True)
```

원리를 보여 주는 코드라 요청의 모양을 모두 검사하지는 않는다. 글자 인코딩이 깨졌거나 지나치게 깊은 입력은 막지 않는다. **스키마는 안내일 뿐 저절로 검사되지 않는다.** 이 코드는 `order_id`만 확인하므로, 스키마에 없는 값이 더 와도 거절하지 않는다. 실제로는 모든 입력을 스키마로 검증한다. 진행 상황, 취소, 구독도 다루지 않는다.

### 직접 불러 보기
AI 앱이 하는 일을 흉내 낸다. 같은 폴더에서 실행한다.

```python
import json
import subprocess
import sys

META = {"io.modelcontextprotocol/protocolVersion": "2026-07-28",
        "io.modelcontextprotocol/clientInfo": {"name": "test-client", "version": "0.1.0"},
        "io.modelcontextprotocol/clientCapabilities": {}}
calls = [
    ("tools/list", {}),
    ("tools/call", {"name": "get_order", "arguments": {"order_id": 1002}}),
    ("tools/call", {"name": "get_order", "arguments": {"order_id": 9}}),
    ("tools/call", {"name": "delete_all", "arguments": {}}),
]
lines = [json.dumps({"jsonrpc": "2.0", "id": i, "method": m, "params": {**p, "_meta": META}})
         for i, (m, p) in enumerate(calls, 1)]
done = subprocess.run([sys.executable, "server.py"], input="\n".join(lines) + "\n",
                      capture_output=True, encoding="utf-8", timeout=10)
for line in done.stdout.splitlines():
    message = json.loads(line)
    result = message.get("result", {})
    if "tools" in result:
        print([t["name"] for t in result["tools"]])
    elif "content" in result:
        print(result["isError"], result["content"][0]["text"])
    else:
        print(message["error"])
# ['get_order']
# False 1002번 주문: 배송 중
# True 9번 주문이 없습니다. 번호를 다시 확인해 주세요.
# {'code': -32602, 'message': 'Unknown tool: delete_all'}
```

### 오류는 두 종류다
| | 언제 | 모양 |
|---|---|---|
| 규격 오류 | 없는 도구, 잘못된 요청 | JSON-RPC `error` |
| 도구 실행 오류 | 값이 틀림, 외부 API 실패 | 정상 결과에 `isError: true` |

실행 오류의 글은 **모델이 읽고 다시 시도하는 단서**다. "실패"보다 "번호를 다시 확인해 주세요"가 낫다. 내부 오류 내용이나 비밀값은 담지 않는다.

### 로컬과 원격
| | stdio | Streamable HTTP |
|---|---|---|
| 도는 곳 | 사용자의 PC | 서버 |
| 권한 | 실행한 사용자의 권한 그대로 | 인증이 필요하다 |
| 비밀값 | 환경 변수로 받는다 | 요청마다 토큰을 확인한다 |
| 알맞을 때 | 내 파일, 개발 도구 | 여러 사람이 쓰는 서비스 |

원격으로 여는 순간 **인터넷에 공개한 API**와 같다. [인증과 인가](../Backend/인증과%20인가.md), 요청 제한, 기록이 필요하다.

## 실무에서 자주 하는 실수
- **`print()`로 디버깅한다.** stdout에 섞여 연결이 깨진다. `print(..., file=sys.stderr)`를 쓴다.
- **이미 있는 API를 그대로 하나씩 도구로 만든다.** 모델이 여러 번 불러야 한다. "내 최근 주문 상태"처럼 **사용자가 하려는 일** 단위로 만든다.
- **수천 줄을 그대로 돌려준다.** [컨텍스트](토큰과%20컨텍스트%20관리.md)가 가득 찬다. 줄이고, 더 있다는 것을 알린다.
- **앱의 확인 창만 믿는다.** 보여 주지 않는 앱도 있을 수 있다. 권한과 한도는 서버에서도 지킨다.
- **옛 규격의 예제를 섞는다.** `initialize`로 시작하는 예제는 이전 규격이다. 옛 앱도 지원해야 한다면 SDK에 맡긴다.

## 스스로 확인할 질문
1. 서버가 "아까 조회한 주문"을 기억하게 만들면 무엇이 문제인가?
2. 외부 API가 실패했을 때 JSON-RPC 오류와 `isError: true` 중 무엇을 쓰겠는가?
3. 이 서버에 환불 도구를 더한다면 서버 쪽에서 무엇을 확인해야 하는가?

<details>
<summary>해설 보기</summary>

1. 규격은 앞 요청에 기대지 않게 한다. 앱이 여러 대화의 요청을 한 연결에 섞어 보내거나 서버를 다시 띄우면 엉뚱한 주문을 가리킨다. 주문 번호를 매번 받는다.
2. `isError: true`다. 요청의 모양은 맞았고 실행이 실패한 것이다. 모델이 읽고 다시 시도하거나 사용자에게 알릴 수 있게 이유를 적는다.
3. 요청한 사용자의 권한, 주문의 주인과 상태, 금액 한도, 이미 환불했는지를 확인한다. 사람의 승인을 거치고, 두 번 불려도 한 번만 환불되게 하며, 기록을 남긴다.

</details>

## 이어서 읽기
- [도구 호출과 에이전트](도구%20호출과%20에이전트.md)
- [LLM 보안](LLM%20보안.md)

## Reference
확인 날짜: 2026-12-26
- [MCP 2026-07-28 - Base protocol](https://modelcontextprotocol.io/specification/2026-07-28/basic)
- [MCP 2026-07-28 - stdio](https://modelcontextprotocol.io/specification/2026-07-28/basic/transports/stdio)
- [MCP 2026-07-28 - Tools](https://modelcontextprotocol.io/specification/2026-07-28/server/tools)
- [MCP 2026-07-28 - Caching](https://modelcontextprotocol.io/specification/2026-07-28/server/utilities/caching)
- [MCP Python SDK](https://github.com/modelcontextprotocol/python-sdk)
