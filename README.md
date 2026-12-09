<div align="center">

# 🧠 Rental Brain

**B2B 렌탈 기업의 고객 상태를 세그먼트로 정의하고, 운영 액션과 KPI로 연결하는 CRM 기반 렌탈 운영 시스템**

![Java](https://img.shields.io/badge/Java-17-007396?style=flat-square&logo=openjdk&logoColor=white)
![Spring Boot](https://img.shields.io/badge/Spring_Boot-6DB33F?style=flat-square&logo=springboot&logoColor=white)
![MariaDB](https://img.shields.io/badge/MariaDB-003545?style=flat-square&logo=mariadb&logoColor=white)
![Vue](https://img.shields.io/badge/Vue_3-4FC08D?style=flat-square&logo=vuedotjs&logoColor=white)

</div>

<br>

## 📌 이 저장소는

팀 프로젝트(**DevOops 팀 · 6명**)로 만든 Rental Brain을 종료 후 개인 저장소로 옮겨, **제가 맡았던 백엔드 부분을 다시 읽고 개선한 기록**입니다.

| 구분 | 내용 |
| --- | --- |
| 프로젝트 기간 | 2025.11.17 ~ 2026.01.09 (한화시스템 BEYOND SW 캠프 최종 프로젝트) |
| 개선 기간 | 2026.01.10 ~ (종료 후 개인 작업) |
| 팀 구성 | 6명, **팀장 · 백엔드** |
| 팀 원본 | [백엔드](https://github.com/DevOops-final-be19/DevOops-Rental-Brain-Backend) · [프론트엔드](https://github.com/DevOops-final-be19/DevOops-Rental-Brain-Frontend) |
| 제 기여 이력 | [커밋 보기](https://github.com/DevOops-final-be19/DevOops-Rental-Brain-Backend/commits?author=thdgudtjr0415) |

<br>

## 🎯 해결하려던 문제

B2B 렌탈 운영은 엑셀과 담당자 경험에 의존하는 경우가 많습니다.

- 계약 · 자산 · 연체 · AS · 피드백 정보가 흩어져 있다
- 재계약과 이탈 위험을 **일어난 뒤에** 알게 된다
- 운영 판단이 담당자마다 다르다

그래서 이 질문에서 출발했습니다.

> 이 고객은 **지금 어떤 상태인가?** → 위험 신호를 **미리 알 수 있는가?** → 그 상태에 맞는 **운영 액션**을 연결할 수 있는가?

<br>

## 🧩 설계 원칙

- 고객을 분류하지 않고 **상태(세그먼트)** 로 정의한다. 세그먼트는 운영 액션의 기준이다.
- 고객은 한 시점에 **하나의 세그먼트**만 가진다.
- 이탈은 세그먼트가 아니라 **결과 지표(KPI)** 로 본다.
- **조회(MyBatis)와 변경(JPA)** 을 분리한다.
- 모든 상태 변화는 **이력 테이블**에 남긴다.

<br>

## ✨ 주요 기능

| 영역 | 기능 |
| --- | --- |
| 고객 · 세그먼트 | 세그먼트 관리, 고객 상태 자동 변경(배치), 세그먼트 전이 이력, 이탈 위험 고객 탐지 |
| 계약 | 계약 · 재계약 관리, 재계약 시점 기반 고객 분류 |
| 자산 · 연체 | 대여 · 회수 · 수리 이력, 연체 상태 감지 |
| 운영 액션 | 프로모션 · 쿠폰 |
| 분석 · 대시보드 | 세그먼트별 고객 분석, 이탈 위험 지표, 위험 사유 분포와 월별 추이 |

<br>

## 👤 제가 맡은 부분

> 아래는 제가 구현한 **백엔드 API** 범위입니다. 분석 · 대시보드의 Vue 화면은 AI 도구의 도움을 받아 작성했습니다.

- 견적 · 상담
- 유입 채널
- 고객 세그먼트 CRUD
- **세그먼트 자동 변경 배치 (Quartz)**
- 고객 분석
- 대시보드 고객 지표

<br>

## 🏗️ 구조

### 조회와 변경의 분리

```mermaid
flowchart LR
    C[Client] --> API[Controller]
    API -->|변경 Command| CS[Command Service]
    API -->|조회 Query| QS[Query Service]
    CS --> JPA[Spring Data JPA]
    QS --> MB[MyBatis Mapper]
    JPA --> DB[(MariaDB)]
    MB --> DB
```

- 상태를 바꾸는 요청은 JPA, 통계와 목록 조회처럼 JOIN이 많은 요청은 MyBatis가 맡습니다.

### 세그먼트 자동 변경 배치

매일 **06:00(Asia/Seoul)** 에 Quartz가 `SegmentRebuildJob`을 실행합니다.

```mermaid
flowchart LR
    Q[Quartz 매일 06:00] --> J[SegmentRebuildJob]
    J --> S[SegmentRebuildBatchService<br/>우선순위 7단계, 단일 트랜잭션]
    S --> T{touched 집합<br/>이미 이동한 고객인가?}
    T -- 아니오 --> M[세그먼트 이동]
    T -- 예 --> X[건너뜀]
    M --> H1[(customer_segment_history)]
    M --> H2[(customer_risk_transition_history)]
```

- 우선순위 순서로 조건을 평가하고, **한 번 실행에 고객당 한 번만** 이동시킵니다(`touched` 집합 공유).
- 세그먼트 이동마다 이력 행을 남깁니다.

### 세그먼트와 이동 조건

고객은 아래 7개 세그먼트 중 하나에 속합니다. (id 1~7: 잠재, 신규, 일반, 이탈 위험, VIP, 블랙리스트, 확장 의사)

배치는 아래 **우선순위 순서**로 실행합니다. 앞 단계에서 이동한 고객은 같은 실행에서 다시 이동하지 않습니다.

| 순서 | 이동 | 조건 |
| :-: | --- | --- |
| 1 | 이탈 위험 → **블랙리스트** | 연체 **90일 이상** (납부 연체·물품 연체 중 미완료 건의 최대 연체 일수) |
| 2 | 신규·일반·VIP·확장 의사 → **이탈 위험** | 아래 5가지 중 **하나라도** 해당 |
| 3 | 잠재 → **신규** | 계약이 **1건이라도 등록**됨 |
| 4 | 신규 → **일반** | 첫 계약 시작일로부터 **3개월 경과**, 해지 계약 제외, 현재 유효한 계약이 1건 이상 |
| 5 | 일반 → **VIP** | 해지 제외 계약의 **누적 계약기간 36개월 이상** 또는 **누적 계약금액 3억원 이상** |
| 6 | 신규·일반·VIP → **확장 의사** | 아래 2가지 중 **하나라도** 해당하고, **해지 요청과 연체(1일 이상)가 없을 것** |
| 7 | 이탈 위험 → **일반 (복귀)** | 해지 요청 없음, 연체 없음(1일 이상), 현재 유효한 계약이 1건 이상 |

<details>
<summary><b>이탈 위험으로 이동하는 5가지 조건 (순서 2)</b></summary>
<br>

| 코드 | 조건 |
| --- | --- |
| `TERMINATION` | 해지 요청한 계약이 있음 |
| `OVERDUE_LT_3M` | 연체 **1~89일** |
| `LOW_SAT` | 최근 3개월 평균 만족도 **2.5점 이하** (최근 3개월 피드백이 1건 이상 있을 때) |
| `EXPIRING_1_3M` | 계약 만료가 **1~3개월 뒤**로 임박 |
| `ENDED_WITHIN_3M` | 계약 기간상 유효한 계약이 없고, 가장 늦은 계약 종료일이 **최근 3개월 이내** |

- 사유가 여러 개면 모두 합쳐 세그먼트 이력(`customer_segment_history`)에 저장합니다.
- 위험 상세 이력(`customer_risk_transition_history`)에는 우선순위가 가장 높은 **대표 사유 1개**를 저장합니다. 우선순위는 해지 요청 → 연체 → 낮은 만족도 → 만료 임박 → 종료 후 3개월 순입니다.

</details>

<details>
<summary><b>확장 의사로 이동하는 2가지 조건 (순서 6)</b></summary>
<br>

| 코드 | 조건 |
| --- | --- |
| `UPSALE_GROWTH_20P` | 최근 3개월 계약금액이 직전 3개월(3~6개월 전)보다 **20% 이상 증가** (직전 3개월 금액이 0보다 클 때) |
| `RENEWAL_3_6M_HIGH_SAT` | 계약 만료가 **3~6개월 뒤**이고, 최근 3개월 평균 만족도가 **4.0점 이상** |

</details>

<details>
<summary><b>용어와 기준</b></summary>
<br>

- 기준일은 배치가 실행되는 날(`CURDATE()`)입니다.
- **유효한 계약**: 시작일 ≤ 오늘 ≤ (시작일 + 계약기간)인 계약입니다. 이탈 위험의 `ENDED_WITHIN_3M`, `EXPIRING_1_3M` 판정을 뺀 단계에서는 해지 계약을 제외합니다.
- **해지 요청**: 계약 상태가 `T`인 계약이 있는 경우입니다.
- **연체**: 납부 연체(`pay_overdue`)와 물품 연체(`item_overdue`) 중 완료(`C`)되지 않은 건입니다.
- 삭제된 고객(`is_deleted`)은 모든 단계에서 제외합니다.
- VIP 조건은 현재 **"또는"** 입니다. (코드 주석에 "나중에 AND로 변경 예정"이라고 적혀 있습니다.)

</details>

<br>

## 🔧 개선 기록

팀 프로젝트가 끝난 뒤 제 담당 코드를 다시 읽으며 고친 내용입니다.

### 세그먼트 상세 카드 조회: 카드당 5번 → 1번 ([e1e3127](https://github.com/thdgudtjr0415/Rental_Brain/commit/e1e3127))

- **상황:** 세그먼트 상세 카드 하나를 만들기 위해 매퍼를 5번 호출했습니다(`getSegmentDetailBase`, `getSegmentAvgStar`, `getTopItemName`, `getTopSupport`, `getTopFeedback`). 화면의 카드 7개를 채우면 35번입니다.
- **수정:** 서브쿼리 JOIN으로 합친 `getSegmentDetailCard` 한 번의 조회로 바꿨습니다.
- **결과:** k6로 측정했습니다(가상 사용자 50명, 2분, **로컬 환경**).

| 항목 | 변경 전 | 변경 후 |
| --- | :-: | :-: |
| 카드 7개 조회 시 DB 호출 | 35회 | **7회** |
| 평균 응답 시간 | 8.56 ms | **7.04 ms** (약 17.8% 감소) |
| p95 응답 시간 | 10.59 ms | **9.52 ms** |

> 한 번의 요청에서 같은 조회를 반복하는 구조이므로 엄밀한 의미의 N+1은 아닙니다. "카드당 5번 조회"로 설명하는 것이 정확합니다. 측정은 로컬에서 한 결과이며 운영 환경의 수치가 아닙니다.

### 세그먼트별 평균 거래금액이 틀리게 계산되던 문제

- **상황:** 세그먼트 상세 카드의 평균 거래금액 식이 `ROUND(C.total_amount) / COUNT(DISTINCT B.id)`였습니다. `SUM` 없이 계약 한 건의 금액을 고객 수로 나누는 식입니다. 같은 매퍼의 차트 쿼리(`getSegmentTradeChart`)는 `SUM(...)`을 써서 같은 값을 맞게 구하고 있었습니다.
- **수정:** 차트 쿼리와 같은 식으로 맞췄습니다(`getSegmentDetailBase`, `getSegmentDetailCard` 두 곳). 고객이 0명인 세그먼트는 `NULL`과 `Division by 0` 경고가 나서, 0을 돌려주도록 `CASE`를 추가했습니다.
- **확인:** 로컬 DB에서 수정 전·후 식을 같은 데이터로 비교했습니다. 수정 후 값은 고객이 있는 모든 세그먼트에서 `총 거래금액 ÷ 고객 수`와 일치합니다.

| 세그먼트 | 고객 수 | 수정 전 | 수정 후 |
| --- | :-: | --: | --: |
| 신규 | 4 | 18,000,000 | 18,000,000 |
| 일반 | 10 | **0** | 21,960,000 |
| 이탈 위험 | 26 | 2,492,308 | 61,569,230.8 |
| VIP | 6 | **0** | 76,800,000 |
| 블랙리스트 | 8 | 1,800,000 | 27,075,000 |
| 확장 의사 | 6 | 6,400,000 | 24,000,000 |
| 잠재 | 0 | NULL | 0 |

> 더미 데이터 기준입니다. 쿼리 결과로 확인했고, 앱 화면에서 값이 바뀐 것을 직접 본 것은 아닙니다.

### 배치가 같은 고객을 이탈 위험과 일반으로 매일 오가게 하던 문제

- **상황:** 이탈 위험 → 일반 복귀 쿼리(`findRiskToNormalTargetsExcluding`)는 해지·연체·유효 계약만 확인했습니다. 반면 이탈 위험으로 보내는 쿼리는 **계약 만료 1~3개월 임박**과 **최근 3개월 평균 별점 2.5 이하**도 사유로 봅니다. 사유가 남아 있어도 복귀하고, 다음 실행에서 다시 이탈 위험이 되는 일이 반복됩니다. `touched`는 한 번의 실행 안에서만 중복을 막습니다.
- **재현:** 원본 데이터에는 해당하는 고객이 없어서, 복사본 DB에서 계약 2건의 기간만 바꿔 만료 임박 고객을 만들었습니다. 배치 7단계를 SQL로 옮겨 6번 연속 실행했습니다. 수정 전에는 매 실행마다 일반과 이탈 위험을 오갔고, 복귀 조건을 추가한 쿼리에서는 이탈 위험에 머물렀습니다.
- **수정:** 복귀 쿼리에 두 조건을 추가했습니다. 만료가 1~3개월 안이면 복귀시키지 않고, 최근 3개월 평균 별점이 2.5 이하여도 복귀시키지 않습니다. 평가가 없는 고객은 이 조건으로 막지 않습니다. 이동 쿼리가 "평가 1건 이상"을 함께 요구하기 때문입니다.
- **확인:** 수정한 조건을 복사본 DB에서 고객별로 비교했습니다. 만료 임박 고객과 낮은 별점 고객은 복귀 대상에서 빠지고, 평가가 없는 고객은 이 조건으로 막히지 않습니다.

> 배치 전체를 Spring 앱으로 실행한 것이 아니라, 저장소의 쿼리를 SQL로 옮겨 실행한 결과입니다. 만료까지 1개월 미만 남은 고객은 위험 사유에서 빠져 일반으로 복귀하는데, 설계상의 한계로 보고 바꾸지 않았습니다.

<br>

## 🛠️ 기술 스택

| 구분 | 사용 기술 |
| --- | --- |
| Backend | Java 17, Spring Boot, Spring Security(JWT), Spring Data JPA, MyBatis, Quartz, Redis |
| Database | MariaDB |
| API 문서 | springdoc OpenAPI(Swagger UI) |
| Frontend | Vue 3, Vite, Pinia, Vue Router, Axios, ECharts |
| 측정 · 협업 | k6, Grafana, Git / GitHub, Notion, Postman |

<br>

## 🤖 AI 도구 사용

| 시점 | 도구 | 사용한 곳 |
| --- | --- | --- |
| 팀 프로젝트 중 | ChatGPT | 세그먼트 배치 작성(비중 큼), 집계 SQL 작성, 오류 해결, Vue 화면 대부분 |
| 종료 후 | Claude | 성능 측정(k6, Grafana), 코드 재검토 |

- 배치의 세그먼트 규칙은 제가 정리해 제안하고, 여러 번의 팀 회의를 거쳐 함께 결정했습니다.

<br>

## 📂 폴더 구조

```text
Rental_Brain
├─ 01_Backend    Spring Boot 서버 (rental-brain), ERD · DDD · 화면 설계 이미지
├─ 02_Frontend   Vue 3 클라이언트
└─ 03_ETC        DDL · DML SQL, 설문 CSV, Postman 컬렉션
```

<br>

## 🗺️ 설계 자료

<details>
<summary><b>물리 모델링 (ERD)</b></summary>
<br>
<img src="./01_Backend/image/Modeling.png" width="900" alt="ERD">
</details>

<details>
<summary><b>도메인 모델 (DDD)</b></summary>
<br>
<img src="./01_Backend/image/DDD.png" width="900" alt="DDD">
</details>

<details>
<summary><b>화면 설계</b></summary>
<br>
<img src="./01_Backend/image/screen1.png" width="900" alt="화면 설계 1">
<img src="./01_Backend/image/screen2.png" width="900" alt="화면 설계 2">
</details>

<details>
<summary><b>WBS</b></summary>
<br>
<img src="./01_Backend/image/WBS.png" width="900" alt="WBS">
</details>

팀 프로젝트의 기획서, 시스템 아키텍처, DDL, 회고 등은 [팀 저장소 위키](https://github.com/DevOops-final-be19/DevOops-Rental-Brain-Backend/wiki)에서 볼 수 있습니다.

<br>

## 📝 참고

- 더미 데이터는 실제 기업명을 기반으로 한 글자를 바꿔 만들었습니다.
