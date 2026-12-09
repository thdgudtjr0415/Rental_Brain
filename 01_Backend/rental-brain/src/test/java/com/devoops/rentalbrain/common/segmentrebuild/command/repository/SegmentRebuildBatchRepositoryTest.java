package com.devoops.rentalbrain.common.segmentrebuild.command.repository;

import jakarta.persistence.EntityManager;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.test.context.ActiveProfiles;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * 이탈 위험(4) → 일반(3) 복귀 쿼리(findRiskToNormalTargetsExcluding) 테스트.
 *
 * 확인하려는 것
 *  - 이탈 위험으로 보낸 사유(만료 임박, 낮은 만족도)가 남아 있으면 복귀시키지 않는다.
 *  - 사유가 없는 고객은 복귀시킨다.
 *
 * 실행 방법
 *  - 로컬 MariaDB의 빈 DB `rental_test`(rental_brain의 테이블 구조만 복사)에 연결한다.
 *  - 접속 주소는 rental_test로 고정하고, 사용자 이름과 비밀번호는
 *    src/test/resources/application-test.yml(gitignore 대상)에서 읽는다.
 *  - 각 테스트는 트랜잭션 안에서 실행되고 끝나면 롤백되므로 DB에 데이터가 남지 않는다.
 */
@DataJpaTest(properties = {
        "spring.datasource.url=jdbc:mariadb://localhost:3306/rental_test",
        "spring.jpa.hibernate.ddl-auto=none"
})
@ActiveProfiles("test")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class SegmentRebuildBatchRepositoryTest {

    private static final long SEGMENT_NORMAL = 3L;
    private static final long SEGMENT_RISK = 4L;

    // 테스트에 쓰는 고객 번호. 시나리오마다 하나씩 쓴다.
    private static final long NO_PROBLEM = 9001L;   // 사유 없음 (평가도 없음)
    private static final long EXPIRING = 9002L;     // 만료 1~3개월 임박
    private static final long LOW_SAT = 9003L;      // 최근 평균 별점 2 (낮은 만족도)
    private static final long HIGH_SAT = 9004L;     // 최근 평균 별점 5

    @Autowired
    private SegmentRebuildBatchRepository repository;

    @Autowired
    private EntityManager em;

    @BeforeEach
    void turnOffForeignKeyCheck() {
        // 이 테스트는 고객·계약·평가만 넣는다.
        // channel, segment, employee 같은 부모 테이블 행을 만들지 않으려고 외래키 검사를 잠시 끈다.
        em.createNativeQuery("SET FOREIGN_KEY_CHECKS = 0").executeUpdate();
    }

    @AfterEach
    void turnOnForeignKeyCheck() {
        // 같은 연결이 다른 테스트에서 재사용되므로 반드시 다시 켠다.
        em.createNativeQuery("SET FOREIGN_KEY_CHECKS = 1").executeUpdate();
    }

    @Test
    @DisplayName("이탈 위험 사유가 없는 고객은 일반으로 복귀한다")
    void 사유_없는_고객은_복귀한다() {
        // given: 이탈 위험(4)이고, 만료까지 10개월 남은 유효 계약이 있는 고객
        insertCustomer(NO_PROBLEM, SEGMENT_RISK);
        insertContract(NO_PROBLEM, NO_PROBLEM, "W", LocalDate.now().minusMonths(2), 12);

        // when
        List<Long> returned = findReturnedIds();

        // then
        assertThat(returned).contains(NO_PROBLEM);
    }

    @Test
    @DisplayName("계약 만료가 1~3개월 안이면 복귀하지 않는다")
    void 만료_임박_고객은_복귀하지_않는다() {
        // given: 이탈 위험(4)이고, 만료까지 약 2개월 남은 유효 계약이 있는 고객
        insertCustomer(EXPIRING, SEGMENT_RISK);
        insertContract(EXPIRING, EXPIRING, "W", LocalDate.now().minusMonths(10), 12);

        // when
        List<Long> returned = findReturnedIds();

        // then
        assertThat(returned).doesNotContain(EXPIRING);
    }

    @Test
    @DisplayName("최근 3개월 평균 별점이 2.5 이하이면 복귀하지 않는다")
    void 낮은_만족도_고객은_복귀하지_않는다() {
        // given: 만료까지 10개월 남은 정상 계약 + 어제 쓴 별점 2 평가 한 건
        insertCustomer(LOW_SAT, SEGMENT_RISK);
        insertContract(LOW_SAT, LOW_SAT, "W", LocalDate.now().minusMonths(2), 12);
        insertFeedback(LOW_SAT, LOW_SAT, 2, LocalDateTime.now().minusDays(1));

        // when
        List<Long> returned = findReturnedIds();

        // then
        assertThat(returned).doesNotContain(LOW_SAT);
    }

    @Test
    @DisplayName("최근 3개월 평균 별점이 2.5보다 높으면 복귀한다")
    void 만족도_높은_고객은_복귀한다() {
        // given: 같은 조건인데 별점이 5점인 고객. 낮은 만족도 조건이 모든 평가 고객을 막는 것은 아닌지 확인한다.
        insertCustomer(HIGH_SAT, SEGMENT_RISK);
        insertContract(HIGH_SAT, HIGH_SAT, "W", LocalDate.now().minusMonths(2), 12);
        insertFeedback(HIGH_SAT, HIGH_SAT, 5, LocalDateTime.now().minusDays(1));

        // when
        List<Long> returned = findReturnedIds();

        // then
        assertThat(returned).contains(HIGH_SAT);
    }

    // 참고: 최근 3개월 평가가 없는 고객(평균 별점이 NULL)은 첫 번째 테스트(NO_PROBLEM)가 이미 확인한다.
    //       평가가 없다는 이유로 복귀가 막히지 않아야 하기 때문이다.

    // ---------------------------------------------------------------
    // 아래는 테스트 데이터를 만드는 도우미 메서드
    // ---------------------------------------------------------------

    private List<Long> findReturnedIds() {
        // 배치가 이번 실행에서 이미 옮긴 고객을 제외하는 목록. 비어 있을 때는 -1을 넣는다(서비스 코드와 같은 방식).
        return repository.findRiskToNormalTargetsExcluding(List.of(-1L)).stream()
                .map(SegmentRebuildBatchRepository.RiskToNormalTargetRow::getCustomerId)
                .toList();
    }

    private void insertCustomer(long id, long segmentId) {
        em.createNativeQuery("""
                INSERT INTO customer
                    (id, customer_code, name, in_charge, call_num, email, business_num, addr,
                     is_deleted, channel_id, segment_id)
                VALUES (?1, ?2, '테스트고객', '담당자', '000', 'test@test.com', '000', '주소',
                        'N', 1, ?3)
                """)
                .setParameter(1, id)
                .setParameter(2, "TC-" + id)
                .setParameter(3, segmentId)
                .executeUpdate();
    }

    /** status: 'T'는 해지, 그 외는 유효 계약. periodMonths: 계약 기간(개월) */
    private void insertContract(long id, long customerId, String status, LocalDate startDate, int periodMonths) {
        em.createNativeQuery("""
                INSERT INTO contract
                    (id, contract_code, name, start_date, contract_period, status,
                     total_amount, pay_method, current_step, cum_id, is_deleted)
                VALUES (?1, ?2, '테스트계약', ?3, ?4, ?5,
                        1000000, 'A', 1, ?6, 'N')
                """)
                .setParameter(1, id)
                .setParameter(2, "TK-" + id)
                .setParameter(3, startDate.atStartOfDay())
                .setParameter(4, periodMonths)
                .setParameter(5, status)
                .setParameter(6, customerId)
                .executeUpdate();
    }

    /** 평가(별점) 한 건을 넣는다. star는 1~5, createdAt은 작성 시각 */
    private void insertFeedback(long id, long customerId, int star, LocalDateTime createdAt) {
        em.createNativeQuery("""
                INSERT INTO feedback
                    (id, feedback_code, title, content, star, create_date,
                     cum_id, category_id, emp_id, channel_id)
                VALUES (?1, ?2, '테스트평가', '테스트', ?3, ?4,
                        ?5, 1, 1, 1)
                """)
                .setParameter(1, id)
                .setParameter(2, "TF-" + id)
                .setParameter(3, star)
                .setParameter(4, createdAt)
                .setParameter(5, customerId)
                .executeUpdate();
    }
}
