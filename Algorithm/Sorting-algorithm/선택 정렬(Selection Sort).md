# 선택 정렬(Selection Sort)

## 순서
1. [정의](#정의)
2. [복잡도](#복잡도)
3. [동작과정](#동작과정)
4. [그림으로 보기](#그림으로-보기)
5. [코드](#코드)

## 정의
  최소값을 찾아서 선택한 인덱스에 값을 교체하는 정렬 알고리즘
  
## 복잡도
  - 시간복잡도 O(n^2)
  - 공간복잡도 O(1) *(입력 배열을 뺀 추가 공간)*

## 동작과정
  1. 주어진 리스트 중에 최소값을 찾는다.
  2. 그 값을 맨 앞에 위치한 값과 교체한다.
  3. 해당 위치를 제외하고 나머지 리스트를 같은 방법으로 교체한다.
  
## 그림으로 보기
줄을 세울 때 가장 작은 사람을 찾아 맨 앞과 자리를 바꾸는 것과 같다. 이미 제자리여도 끝까지 훑어 확인하므로, 정렬된 배열을 넣어도 빨라지지 않는다.

![선택 정렬이 5, 3, 8, 1, 4를 정렬하는 과정](../images/selection-sort.svg)

## 코드
  ```java
  public void selection_sort(int[] array){
    int min_index, temp;    
    for(int i=0; i<array.length-1; i++){
      min_index = i;
      for(int j=i+1; j<array.length; j++){
        if(array[j] < array[min_index])
          min_index = j;
      }
      temp = array[min_index];
      array[min_index] = array[i];
      array[i] = temp;
    }
  }
  ```
