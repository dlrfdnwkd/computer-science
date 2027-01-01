# PHP

> **한 줄 요약**: PHP는 **요청이 올 때마다 새로 시작하고 끝나면 치우는** 웹 언어다. 워드프레스와 Laravel로 지금도 널리 쓰인다. 옛 글의 PHP와 지금의 PHP는 많이 다르니 타입과 엄격한 비교를 쓰는 요즘 방식으로 배운다.

## 어디에 쓰는가
홈페이지와 쇼핑몰, 워드프레스 고치기, Laravel이나 Symfony로 만드는 서비스에 쓴다. 이미 있는 것을 고치는 일이 많다. 확인일에 보안 지원을 받는 것은 8.2~8.6이고, 8.2는 2026년 말에 끝난다.

## 핵심 문법

### 1. 기본
```php
<?php
declare(strict_types=1);

$name = '사과';
$count = 3;
echo "$name {$count}개\n";                         // 사과 3개
echo '$name', "\n";                               // $name

$stock = ['사과' => 3, '배' => 0];                  // 배열 하나가 목록이자 맵이다
$stock['귤'] = 5;
foreach ($stock as $fruit => $n) {
    if ($n === 0) continue;
    echo "$fruit=$n ";
}
echo "\n", $stock['감'] ?? '없음', "\n";
// 사과=3 귤=5
// 없음
```

변수 앞에 `$`가 붙고, 글자는 `.`으로 잇는다. 큰따옴표 안에서만 변수가 풀린다. 배열은 넣은 순서를 지킨다.

### 2. 비교는 `===`
```php
<?php
var_dump(0 == 'a');            // bool(false)
var_dump('1' == '01');         // bool(true)
var_dump('1' === '01');        // bool(false)
var_dump(in_array('01', [1, 2]), in_array('01', [1, 2], true));
// bool(true)
// bool(false)
```

`==`는 타입을 맞춰 보며 견준다. 첫 줄은 PHP 7까지 참이었다. 옛 코드를 올릴 때 조심할 곳이다. `===`를 쓰고, `in_array`에도 셋째 값으로 `true`를 준다.

### 3. 타입, 클래스, enum
```php
<?php
declare(strict_types=1);

enum Status: string {
    case Paid = 'paid';
    case Canceled = 'canceled';
    public function label(): string {
        return match ($this) { self::Paid => '결제됨', self::Canceled => '취소됨' };
    }
}

final readonly class Order {
    public function __construct(public int $id, public Status $status, public ?string $memo = null) {}
    public function cancel(): self { return new self($this->id, Status::Canceled, $this->memo); }
}

$order = new Order(7, Status::from('paid'));
echo $order->cancel()->status->label(), ' ', $order->status->label(), "\n";      // 취소됨 결제됨
echo $order->memo ?? '메모 없음', "\n";                                          // 메모 없음
try {
    $order->id = 8;
} catch (Error $e) {
    echo $e->getMessage(), "\n";                                                 // Cannot modify readonly property Order::$id
}
```

생성자의 인자에 `public`을 붙이면 속성까지 한 번에 만들어진다. `match`는 `===`로 견주고, 맞는 것이 없으면 오류를 낸다. `readonly`는 다시 넣지 못하게 막는다.

### 4. 함수와 배열 다루기
```php
<?php
$orders = [['민수', 100], ['지영', 300], ['민수', 200]];
$big = array_filter($orders, fn($o) => $o[1] >= 200);
echo json_encode(array_column($big, 0), JSON_UNESCAPED_UNICODE), "\n";       // ["지영","민수"]
echo implode(',', array_keys($big)), "\n";                                  // 1,2

$sum = [];
foreach ($orders as [$who, $price]) $sum[$who] = ($sum[$who] ?? 0) + $price;
arsort($sum);
echo json_encode($sum, JSON_UNESCAPED_UNICODE), "\n";                        // {"민수":300,"지영":300}

function lines() { foreach (['a', 'b'] as $x) yield $x; }                   // 하나씩 만든다
foreach (lines() as $i => $x) echo "$i$x ";
echo "\n";                                                                   // 0a 1b
```

`array_filter`는 **원래 번호를 그대로 둔다.** 그대로 JSON으로 바꾸면 목록이 아니라 객체가 될 수 있다. `array_values`로 번호를 새로 매긴다.

### 5. 참조라는 함정
```php
<?php
$a = [1, 2, 3];
foreach ($a as &$x) $x *= 2;
foreach ($a as $x) {}
echo implode(',', $a), "\n";       // 2,4,4
```

첫 반복이 끝나도 `$x`는 마지막 칸을 가리킨다. 둘째 반복이 그 칸에 값을 써 버린다. `&`를 썼다면 바로 `unset($x)`를 한다. 되도록 `array_map`을 쓴다.

## 웹에서 쓰기
```php
<?php
$pdo = new PDO($dsn, $user, $password, [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$st = $pdo->prepare('SELECT id, name FROM member WHERE email = ?');      // 값은 따로 보낸다
$st->execute([$email]);
$row = $st->fetch(PDO::FETCH_ASSOC);
?>
<p><?= htmlspecialchars($row['name'] ?? '없음') ?></p>
```

- 요청마다 새로 시작하므로 한 요청의 변수가 다음 요청에 남지 않는다. 메모리를 조금 흘려도 덜 위험하고, 대신 요청 사이에 남길 것은 DB나 Redis에 둔다. FrankenPHP나 Swoole처럼 계속 떠 있는 방식에서는 이 가정이 깨진다.
- 비밀번호는 `password_hash`로 저장하고 `password_verify`로 확인한다. `md5`는 쓰지 않는다.
- 새로 만든다면 라우팅, 보안, DB를 갖춘 Laravel이나 Symfony에서 시작한다. 라이브러리는 Composer로 받는다.

## 실무에서 자주 하는 실수
- **운영에서 오류를 화면에 보인다.** 경로와 쿼리가 드러난다. `display_errors`를 끄고 로그로 남긴다.
- **올린 파일을 웹에서 열리는 폴더에 둔다.** `.php`가 올라가면 서버에서 실행된다. 밖에 두고 이름을 바꾼다.
- **`strlen`으로 한글을 센다.** 바이트 수다. `mb_strlen`을 쓴다.
- **워드프레스 플러그인을 쌓아 두고 올리지 않는다.** 쓰지 않는 것은 지우고 나머지는 바로 올린다.

## 스스로 확인할 질문
1. `if (strpos($text, '사과'))`가 "사과 주스"에서 거짓이 된다. 왜 그런가?
2. 전역 변수에 접속자 수를 더했는데 늘 1이다. 왜 그런가?
3. PHP 7.4 서비스를 8로 올린다. 무엇부터 확인하겠는가?

<details>
<summary>해설 보기</summary>

1. 첫 글자에서 찾아 `0`을 돌려주고, `0`은 거짓으로 읽힌다. `str_contains`를 쓴다.
2. 요청마다 새로 시작한다. Redis의 `INCR`이나 DB에 센다.
3. 쓰는 라이브러리와 플러그인이 되는지 본다. 그다음 `==` 비교, 없어진 함수, 더 엄격해진 오류를 정적 분석 도구와 테스트로 찾는다. 시험 환경에서 로그를 보고 옮긴다.

</details>

## 이어서 읽기
- [JavaScript, jQuery, React, Laravel은 무엇이 다른가](언어와%20라이브러리와%20프레임워크.md)
- [언어 고르기](언어%20고르기.md)
- [웹 보안](../Web/웹%20보안.md)
- [서버가 그리는 화면과 jQuery](../Web/서버가%20그리는%20화면과%20jQuery.md)

## Reference
확인 날짜: 2026-12-27 (번호가 붙은 예시는 php.net의 브라우저 실행기(PHP 8.6.0)에서 돌렸다. "웹에서 쓰기" 예시는 실행하지 못했다)
- [PHP - 지원하는 버전](https://www.php.net/supported-versions.php)
- [PHP - 비교표](https://www.php.net/manual/en/types.comparisons.php)
- [PHP - htmlspecialchars](https://www.php.net/manual/en/function.htmlspecialchars.php)
- [PHP - 새 버전 소식](https://www.php.net/releases/)
