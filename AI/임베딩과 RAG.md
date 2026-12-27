# 임베딩과 RAG

> **한 줄 요약**: RAG는 질문과 관련된 자료를 먼저 찾아서 LLM에게 함께 주는 방법이다. 답의 품질은 대부분 **찾기(검색)** 에서 갈린다.

## 왜 필요한가
LLM은 우리 회사의 휴가 규정도, 어제 바뀐 가격도 모른다. 이런 정보를 넣는 방법은 세 가지다.

| 방법 | 어울리는 때 |
|---|---|
| 프롬프트에 통째로 넣기 | 자료가 적다. **가장 단순하므로 먼저 시도한다** |
| **RAG** | 자료가 많거나, 자주 바뀌거나, 사람마다 볼 수 있는 범위가 다르다 |
| 파인튜닝 | 지식보다 말투나 형식, 특정 작업 방식을 익히게 하고 싶다 |

## 핵심 개념

### 임베딩(Embedding)
글을 숫자 목록(벡터)으로 바꾼 것이다. 뜻이 비슷한 글은 가까운 벡터가 된다. "환불하고 싶어요"와 "돈을 돌려받고 싶어요"는 겹치는 단어가 거의 없어도 가깝다.

얼마나 가까운지는 보통 **코사인 유사도**로 잰다.

```java
public class Cosine {
    static double cosine(double[] a, double[] b) {
        double dot = 0, lengthA = 0, lengthB = 0;
        for (int i = 0; i < a.length; i++) {
            dot += a[i] * b[i];
            lengthA += a[i] * a[i];
            lengthB += b[i] * b[i];
        }
        return dot / (Math.sqrt(lengthA) * Math.sqrt(lengthB));
    }

    public static void main(String[] args) {
        // 실제 벡터는 수백~수천 개의 숫자다. 이해를 돕기 위해 3개로 줄였다
        double[] refund   = {0.9, 0.1, 0.0};   // "환불하고 싶어요"
        double[] money    = {0.8, 0.2, 0.1};   // "돈을 돌려받고 싶어요"
        double[] delivery = {0.1, 0.9, 0.2};   // "배송이 언제 오나요"

        // 1에 가까울수록 뜻이 가깝다
        System.out.printf("%.2f%n", cosine(refund, money));      // 0.98
        System.out.printf("%.2f%n", cosine(refund, delivery));   // 0.21
    }
}
```

### RAG의 흐름
```mermaid
flowchart TB
    subgraph P[미리 준비]
        A[문서] --> B[조각으로 나누기] --> C[임베딩] --> D[(검색 저장소)]
    end
    subgraph Q[질문이 왔을 때]
        E[질문] --> F[권한 안에서 검색] --> G[다시 순위 매기기] --> H[자료와 질문을 LLM에 전달] --> I[출처가 있는 답변]
    end
    D --> F
```

### 검색 품질을 올리는 방법
위에서부터 차례로 시도한다.

1. **원본 정리**: 옛 규정과 새 규정이 함께 있으면 무엇을 해도 틀린다. 지난 문서를 뺀다.
2. **의미 있는 단위로 나누기**: 글자 수로만 자르지 않고 제목과 문단을 따라 나눈다. 조각마다 문서 제목, 날짜, 출처를 붙인다.
3. **하이브리드 검색**: 벡터 검색은 뜻에 강하지만 `TS-999` 같은 **코드, 이름, 번호**를 놓칠 수 있다. 키워드 검색(BM25)을 함께 쓴다.
4. **재정렬(Rerank)**: 넉넉히 찾은 뒤 질문과의 관련도를 더 정밀하게 다시 매겨 상위 몇 개만 넣는다.

### 벡터 DB가 꼭 필요한가
이미 PostgreSQL을 쓴다면 `pgvector` 확장으로 시작할 수 있다. 원본 데이터, 권한, 벡터를 한곳에서 관리하는 장점이 크다.

```sql
CREATE EXTENSION vector;
CREATE TABLE chunk (
    id        BIGSERIAL PRIMARY KEY,
    team_id   BIGINT NOT NULL,
    source    TEXT   NOT NULL,
    content   TEXT   NOT NULL,
    embedding VECTOR(1024)              -- 임베딩 모델의 차원 수와 같아야 한다
);
CREATE INDEX ON chunk USING hnsw (embedding vector_cosine_ops);

SELECT source, content
FROM chunk
WHERE team_id = 3                       -- 볼 수 있는 자료만 찾는다
ORDER BY embedding <=> $1               -- <=> 는 코사인 거리, $1은 질문의 벡터
LIMIT 5;
```

`HNSW` 같은 인덱스는 빠른 대신 가장 가까운 것을 가끔 놓치는 **근사** 검색이다. 데이터가 적으면 인덱스 없이 정확하게 찾는 편이 낫다.

`WHERE`로 거르면서 HNSW를 쓰면 결과가 모자랄 수 있다. `team_id`에도 인덱스를 만들고, pgvector 0.8 이상 1.0 미만이라면 `SET hnsw.iterative_scan = strict_order;`를 켠다.

## 실무에서 자주 하는 실수
- **답이 틀리면 프롬프트부터 고친다.** 먼저 **찾아온 자료에 정답이 있었는지** 본다. 없었다면 검색 문제다.
- **권한을 LLM에게 맡긴다.** "권한 없는 내용은 말하지 마"는 막지 못한다. **검색 단계에서** 볼 수 있는 자료만 가져온다.
- **임베딩 모델을 바꾸고 기존 벡터를 그대로 쓴다.** 모델이 다르면 비교할 수 없다. 전부 다시 만든다.
- **많이 넣을수록 좋다고 믿는다.** 관련 없는 조각은 답을 흐리고 비용을 늘린다.
- **원본이 지워졌는데 조각은 남아 있다.** 수정과 삭제를 검색 저장소에도 반영한다.
- **못 찾았을 때를 정하지 않는다.** 근거가 없으면 "자료에서 찾지 못했습니다"라고 답하게 한다.

## 스스로 확인할 질문
1. "오류 코드 E-1024"를 벡터 검색만으로 찾으면 왜 실패할 수 있는가?
2. 틀린 답이 나왔을 때 검색 문제인지 생성 문제인지 어떻게 나누는가?
3. 우리 자료의 양이라면 RAG 없이 통째로 넣을 수 있지 않은가?

<details>
<summary>해설 보기</summary>

1. 임베딩은 뜻이 비슷한 글을 찾는다. `E-1024`와 `E-1025`는 뜻으로는 거의 같아 보인다. 정확한 글자를 찾는 키워드 검색을 함께 쓴다.
2. 모델에 실제로 넘긴 자료를 본다. 정답이 그 안에 없으면 검색 문제, 있는데 틀렸으면 생성 문제다. 그래서 넘긴 자료를 기록해 두어야 한다.
3. 자료가 적고 자주 바뀌지 않으며 **모두가 봐도 되는 자료라면** 그렇다. 단순하고 검색 실패도 없다. 다만 토큰 비용과 시간이 매번 들고 너무 길면 정확도가 떨어질 수 있으니 둘을 평가로 비교한다.

</details>

## 이어서 읽기
- [LLM 평가](LLM%20평가.md)
- [LLM 보안](LLM%20보안.md)
- [토큰과 컨텍스트 관리](토큰과%20컨텍스트%20관리.md)
- [모델 고르기와 파인튜닝](모델%20고르기와%20파인튜닝.md)
- [RAG 검색 품질 높이기](RAG%20검색%20품질%20높이기.md)

## Reference
확인 날짜: 2026-12-26
- [Retrieval-Augmented Generation for Knowledge-Intensive NLP Tasks (2020)](https://arxiv.org/abs/2005.11401)
- [Anthropic - Contextual Retrieval](https://www.anthropic.com/engineering/contextual-retrieval)
- [pgvector](https://github.com/pgvector/pgvector)
- [OpenAI Docs - Embeddings](https://developers.openai.com/api/docs/guides/embeddings)
- [Claude Docs - Embeddings](https://platform.claude.com/docs/en/build-with-claude/embeddings)
