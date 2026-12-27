# Ruby

> **한 줄 요약**: Ruby는 일본의 마쓰모토 유키히로가 **사람이 즐겁게 쓰도록** 만든 언어다. 모든 것이 객체이고 문장처럼 읽힌다. 웹 프레임워크 Ruby on Rails로 널리 알려졌다.

## 왜 필요한가
Rails는 "정해진 대로 하면 설정이 필요 없다"는 생각으로 웹 서비스를 아주 빨리 만들게 했고, 스프링 부트를 비롯한 많은 도구에 영향을 주었다. 작은 팀이 빨리 만들어 볼 때 지금도 좋은 선택이다. GitHub과 Shopify도 Rails로 시작했다.

## 핵심 개념

### 1. 기본 문법
```ruby
name = "사과"
count = 3
puts "#{name} #{count}개"                 # 사과 3개

def price(item, count: 1)                 # 이름으로 넘기는 값
  1000 * count                            # 마지막 값이 저절로 돌아간다
end
puts price("사과", count: 2)               # 2000

puts "재고 있음" if count > 0              # 재고 있음
puts "품절" unless count > 0

stock = { "사과" => 3, "배" => 0 }
puts stock["감"].inspect                   # nil
puts stock.fetch("감", 0)                  # 0
```

`false`와 `nil`만 거짓이다. **`0`과 `""`은 참**이다. JavaScript, Python과 다르다.

### 2. 모든 것이 객체
```ruby
puts 5.even?                              # false
puts -3.abs                               # 3
puts "level".reverse == "level"           # true
puts nil.to_a.inspect                     # []
puts [3, 1, 2].sort.first                 # 1
```

물음표로 끝나면 참/거짓을 묻고, 느낌표로 끝나면 대개 **원본을 바꾼다**(`sort`와 `sort!`).

### 3. 블록: 코드를 넘긴다
Ruby의 중심이다. 메서드에 `{ }`나 `do ... end`로 할 일을 건넨다.

```ruby
prices = [100, 200, 300]
puts prices.select { |p| p >= 200 }.sum                      # 500
puts prices.map { it * 2 }.inspect                           # [200, 400, 600]

orders = [["민수", 100], ["지영", 300], ["민수", 200]]
totals = orders.group_by(&:first).transform_values { |v| v.sum(&:last) }
puts totals.map { |k, v| "#{k}=#{v}" }.join(", ")             # 민수=300, 지영=300

def with_log(name)
  puts "#{name} 시작"
  result = yield                                             # 받은 블록을 실행한다
  puts "#{name} 끝"
  result
end
puts with_log("결제") { 42 }
# 결제 시작
# 결제 끝
# 42
```

매개변수가 하나면 `it`으로 쓸 수 있다(Ruby 3.4부터).

### 4. 클래스와 모듈
```ruby
module Discountable
  def discounted(rate) = price - (price * rate).to_i
end

class Item
  include Discountable                    # 기능을 섞는다
  attr_reader :name, :price               # 읽기 메서드를 만들어 준다

  def initialize(name, price)
    @name = name                          # @가 붙으면 객체의 값
    @price = price
  end

  def to_s = "#{name} #{price}원"
end

book = Item.new("책", 12000)
puts book                                 # 책 12000원
puts book.discounted(0.1)                 # 10800

Point = Data.define(:x, :y)               # 바뀌지 않는 값 객체
a = Point.new(x: 1, y: 2)
puts a == Point.new(x: 1, y: 2)           # true
puts a.with(y: 5).y                       # 5
```

### 5. 오리 타입과 열린 클래스
"오리처럼 걷고 울면 오리다." 타입 이름이 아니라 **그 메서드가 있는지**만 본다. 있던 클래스에도 메서드를 더할 수 있다.

```ruby
class Integer
  def won = "#{to_s.reverse.scan(/\d{1,3}/).join(",").reverse}원"
end
puts 1234567.won                          # 1,234,567원
```

편하지만 **모든 곳에 영향을 준다.** 라이브러리 둘이 같은 이름을 더하면 찾기 어려운 버그가 된다. 회사 코드에서는 아낀다.

### 6. 예외와 정리
```ruby
def order(n)
  raise ArgumentError, "수량이 틀림" if n <= 0
  "주문 #{n}"
end

begin
  puts order(1)                           # 주문 1
  puts order(0)
rescue ArgumentError => e
  puts "거절: #{e.message}"                # 거절: 수량이 틀림
ensure
  puts "정리"                              # 정리
end
```

### Rails 맛보기
규칙대로 이름을 지으면 나머지를 맞춰 준다. (이 예시는 실행하지 못했다. 위의 예시들은 실행했다.)

```ruby
class Order < ApplicationRecord           # orders 테이블과 저절로 이어진다
  belongs_to :member
  validates :quantity, numericality: { greater_than: 0 }
  scope :recent, -> { order(created_at: :desc).limit(20) }
end
```

규칙을 모르면 "이게 어디서 온 거지?"가 된다. 마법처럼 보이는 것마다 규칙이 있다.

## 실무에서 자주 하는 실수
- **`if count`로 0을 거르려 한다.** 0도 참이다. `count > 0`이나 `count.positive?`를 쓴다.
- **`rescue => e`로 모두 잡고 넘어간다.** 이름을 잘못 쓴 버그(`NoMethodError`)까지 숨는다. 예상한 것만 잡는다.
- **목록에서 하나씩 연결된 자료를 읽는다.** [N+1 쿼리](../Backend/JPA와%20영속성%20컨텍스트.md)다. Rails에서는 `includes`를 쓴다.
- **타입이 없어 이름만 믿는다.** 테스트를 두텁게 하고, 큰 코드라면 RBS나 Sorbet으로 타입을 더한다.

## 스스로 확인할 질문
1. `puts "있음" if 0`은 무엇을 출력하는가?
2. `list.sort`와 `list.sort!`는 무엇이 다른가?
3. 큰 회사 코드에서 `String`에 메서드를 더하자는 의견에 어떻게 답하겠는가?

<details>
<summary>해설 보기</summary>

1. "있음"이 나온다. 거짓은 `false`와 `nil`뿐이다.
2. `sort`는 정렬한 새 목록을 주고 원본은 그대로다. `sort!`는 원본을 바꾼다.
3. 되도록 하지 않는다. 모든 곳의 문자열이 바뀌고 다른 라이브러리와 부딪힐 수 있다. 보통의 메서드나 모듈로 만든다. 꼭 필요하면 정한 파일에서만 켜지는 `refine`을 쓴다.

</details>

## 이어서 읽기
- [Python](Python.md)
- [객체지향](../Design/객체지향.md)
- [언어 고르기](언어%20고르기.md)

## Reference
확인 날짜: 2026-12-27 (예시는 Ruby 4.0에서 실행)
- [Ruby - Downloads (확인한 버전 4.0.10)](https://www.ruby-lang.org/en/downloads/)
- [Ruby - Methods](https://docs.ruby-lang.org/en/master/syntax/methods_rdoc.html)
- [Ruby on Rails Guides](https://guides.rubyonrails.org/)
