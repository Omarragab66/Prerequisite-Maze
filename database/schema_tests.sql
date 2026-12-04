-- =====================================================================
-- schema_tests.sql  (optional extra, run AFTER 01_schema.sql)
-- Proves that each constraint/trigger really rejects bad data.
-- Everything is rolled back: the database stays empty.
-- Run with:  psql -v ON_ERROR_STOP=1 -f database/schema_tests.sql
-- Each line prints PASS (the bad row was rejected) or FAIL.
-- =====================================================================
BEGIN;

-- minimal good data -----------------------------------------------------
INSERT INTO program VALUES ('CS', 'Computer Science');
INSERT INTO curriculum_version VALUES ('CS', '2021', 2021), ('CS', '2024', 2024);
INSERT INTO course VALUES (1), (2), (3);
INSERT INTO course_version VALUES (1,'v1','CS101','Intro',3), (2,'v1','CS201','Databases',3), (3,'v1','CS999','Other',3);
INSERT INTO curriculum_course VALUES ('CS','2021',1,'v1'), ('CS','2021',2,'v1'), ('CS','2024',1,'v1');
INSERT INTO term VALUES (2026,'Fall','2026-09-20','2027-01-10');
INSERT INTO room VALUES ('A','101',2), ('A','102',30);
INSERT INTO time_slot VALUES ('Sunday','09:00','10:30');
INSERT INTO instructor VALUES (1,'Dr. Test');
INSERT INTO section VALUES (2026,'Fall',1,1,1,2);               -- capacity 2
INSERT INTO section_meeting VALUES (2026,'Fall',1,1,'Sunday','09:00','10:30','A','101');
INSERT INTO section VALUES (2026,'Fall',1,3,1,2);               -- empty section, used by the status/grade tests
INSERT INTO student VALUES (1,'S1',2021,'CS','2021'), (2,'S2',2021,'CS','2021'),
                           (3,'S3',2021,'CS','2021'), (4,'S4',2024,'CS','2024');
INSERT INTO registration VALUES (1,2026,'Fall',1,1,'registered',NULL),
                                (2,2026,'Fall',1,1,'registered',NULL);

-- helper: run a statement that MUST fail ---------------------------------
CREATE FUNCTION pg_temp.must_fail(label text, stmt text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    EXECUTE stmt;
    RAISE NOTICE 'FAIL  %  (statement was accepted)', label;
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'PASS  %  -> %', label, SQLERRM;
END $$;

-- tests -------------------------------------------------------------------
SELECT pg_temp.must_fail('equivalence lower>=higher',
  $$INSERT INTO course_equivalence VALUES (2,1)$$);
SELECT pg_temp.must_fail('equivalence course with itself',
  $$INSERT INTO course_equivalence VALUES (1,1)$$);
SELECT pg_temp.must_fail('term end before start',
  $$INSERT INTO term VALUES (2027,'Spring','2027-06-01','2027-02-01')$$);
SELECT pg_temp.must_fail('bad season',
  $$INSERT INTO term VALUES (2027,'Winter','2027-02-01','2027-06-01')$$);
SELECT pg_temp.must_fail('time slot end before start',
  $$INSERT INTO time_slot VALUES ('Monday','12:00','10:00')$$);
SELECT pg_temp.must_fail('room capacity zero',
  $$INSERT INTO room VALUES ('B','1',0)$$);
SELECT pg_temp.must_fail('withdrawn with a grade',
  $$INSERT INTO registration VALUES (4,2026,'Fall',1,3,'withdrawn',50)$$);
SELECT pg_temp.must_fail('completed without a grade',
  $$INSERT INTO registration VALUES (4,2026,'Fall',1,3,'completed',NULL)$$);
SELECT pg_temp.must_fail('grade above 100',
  $$INSERT INTO registration VALUES (4,2026,'Fall',1,3,'completed',101)$$);
SELECT pg_temp.must_fail('B13: course not in student curriculum (course 2 is not in 2024)',
  $$INSERT INTO section VALUES (2026,'Fall',2,1,1,2)$$ || ';' ||
  $$INSERT INTO registration VALUES (4,2026,'Fall',2,1,'registered',NULL)$$);
SELECT pg_temp.must_fail('B3: section is full (capacity 2, 2 registered)',
  $$INSERT INTO registration VALUES (3,2026,'Fall',1,1,'registered',NULL)$$);
SELECT pg_temp.must_fail('B3: section capacity above room capacity',
  $$UPDATE section SET capacity = 5 WHERE course_id = 1$$);
SELECT pg_temp.must_fail('B3: section capacity below active registrations',
  $$UPDATE section SET capacity = 1 WHERE course_id = 1$$);
SELECT pg_temp.must_fail('B3: room shrinks below section capacity',
  $$UPDATE room SET capacity = 1 WHERE room_number = '101'$$);
SELECT pg_temp.must_fail('B3: new meeting in a room that is too small',
  $$INSERT INTO section VALUES (2026,'Fall',1,2,1,10);
    INSERT INTO section_meeting VALUES (2026,'Fall',1,2,'Sunday','09:00','10:30','A','101')$$);
SELECT pg_temp.must_fail('B10: prerequisite member (course 3) is not in the 2021 curriculum',
  $$INSERT INTO prerequisite_group VALUES ('CS','2021',2,'v1',1,'prerequisite');
    INSERT INTO prerequisite_group_member VALUES ('CS','2021',2,'v1',1,3,'v1')$$);
SELECT pg_temp.must_fail('B11: course is its own prerequisite',
  $$INSERT INTO prerequisite_group VALUES ('CS','2021',1,'v1',1,'prerequisite');
    INSERT INTO prerequisite_group_member VALUES ('CS','2021',1,'v1',1,1,'v1')$$);
SELECT pg_temp.must_fail('B12: same section twice in same slot',
  $$INSERT INTO section_meeting VALUES (2026,'Fall',1,1,'Sunday','09:00','10:30','A','102')$$);

-- things that MUST be accepted ---------------------------------------------
DO $$
BEGIN
    -- a withdrawn student frees the seat, so a third student can take it
    UPDATE registration SET registration_status = 'withdrawn'
    WHERE student_id = 2;
    INSERT INTO registration VALUES (3,2026,'Fall',1,1,'registered',NULL);
    RAISE NOTICE 'PASS  withdrawal frees a seat for another student';

    -- B13 with equivalence: student 4 (2024 curriculum has course 1 only) may take
    -- course 2 once courses 1 and 2 are declared equivalent
    INSERT INTO section VALUES (2026,'Fall',2,2,1,2);
    INSERT INTO course_equivalence VALUES (1,2);
    INSERT INTO registration VALUES (4,2026,'Fall',2,2,'registered',NULL);
    RAISE NOTICE 'PASS  registration accepted through an equivalent course (B13)';

    -- D13: two sections in the same room and slot ARE accepted (detected by query later)
    INSERT INTO section VALUES (2026,'Fall',3,1,1,2);
    INSERT INTO section_meeting VALUES (2026,'Fall',3,1,'Sunday','09:00','10:30','A','101');
    RAISE NOTICE 'PASS  deliberate room double booking is accepted (D13)';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'FAIL  a valid action was rejected: %', SQLERRM;
END $$;

ROLLBACK;
