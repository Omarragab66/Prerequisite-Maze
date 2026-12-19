-- =====================================================================
-- The Prerequisite Maze: Curriculum and Timetable
-- 03_queries.sql (Phase 7, PostgreSQL / psql)
-- Run from the project root with psql so each result goes to its own file.
-- Passing is derived from completed attempts with grade >= 60.
-- The fixed reference date is 2026-12-01.
-- =====================================================================

\pset pager off
\pset null '(null)'

-- Q1. Students who are not registered for the selected section and have an
-- unsatisfied prerequisite group. A group is OR; groups are AND. A passed
-- prerequisite must have ended before the target term starts.
\o results/query_01.txt
\echo 'Q1: Students blocked from Spring 2027 Databases (course 5, section 1) by missing prerequisites'
WITH target_section AS (
    SELECT s.term_year, s.season, s.course_id, s.section_number,
           target_term.start_date AS target_term_start_date
    FROM section s
    JOIN term target_term
      ON target_term.term_year = s.term_year
     AND target_term.season = s.season
    WHERE s.term_year = 2027
      AND s.season = 'Spring'
      AND s.course_id = 5
      AND s.section_number = 1
), passed_courses AS (
    SELECT DISTINCT r.student_id, r.course_id,
           passed_term.end_date AS passed_term_end_date
    FROM registration r
    JOIN term passed_term
      ON passed_term.term_year = r.term_year
     AND passed_term.season = r.season
    WHERE r.registration_status = 'completed'
      AND r.grade >= 60
)
SELECT st.student_id,
       st.student_name,
       st.program_code || '-' || st.curriculum_label AS curriculum,
       ts.term_year,
       ts.season,
       ts.course_id AS target_course_id,
       pg.group_number AS missing_prerequisite_group,
       string_agg(DISTINCT alt_cv.title, ' OR ' ORDER BY alt_cv.title) AS alternatives_not_yet_passed
FROM target_section ts
JOIN student st
  ON true
JOIN curriculum_course target_cc
  ON target_cc.program_code = st.program_code
 AND target_cc.curriculum_label = st.curriculum_label
 AND target_cc.course_id = ts.course_id
JOIN prerequisite_group pg
  ON pg.program_code = target_cc.program_code
 AND pg.curriculum_label = target_cc.curriculum_label
 AND pg.target_course_id = target_cc.course_id
 AND pg.target_course_version_label = target_cc.course_version_label
 AND pg.group_type = 'prerequisite'
JOIN prerequisite_group_member pgm
  ON pgm.program_code = pg.program_code
 AND pgm.curriculum_label = pg.curriculum_label
 AND pgm.target_course_id = pg.target_course_id
 AND pgm.target_course_version_label = pg.target_course_version_label
 AND pgm.group_number = pg.group_number
JOIN course_version alt_cv
  ON alt_cv.course_id = pgm.member_course_id
 AND alt_cv.course_version_label = pgm.member_course_version_label
WHERE NOT EXISTS (
          SELECT 1
          FROM registration already
          WHERE already.student_id = st.student_id
            AND already.term_year = ts.term_year
            AND already.season = ts.season
            AND already.course_id = ts.course_id
            AND already.section_number = ts.section_number
            AND already.registration_status <> 'withdrawn'
      )
  AND NOT EXISTS (
          SELECT 1
          FROM prerequisite_group_member satisfied_member
          JOIN passed_courses passed
            ON passed.student_id = st.student_id
           AND passed.passed_term_end_date < ts.target_term_start_date
           AND (
                passed.course_id = satisfied_member.member_course_id
                OR EXISTS (
                    SELECT 1
                    FROM course_equivalence ce
                    WHERE (ce.lower_course_id = satisfied_member.member_course_id
                       AND ce.higher_course_id = passed.course_id)
                       OR (ce.higher_course_id = satisfied_member.member_course_id
                       AND ce.lower_course_id = passed.course_id)
                )
           )
          WHERE satisfied_member.program_code = pg.program_code
            AND satisfied_member.curriculum_label = pg.curriculum_label
            AND satisfied_member.target_course_id = pg.target_course_id
            AND satisfied_member.target_course_version_label = pg.target_course_version_label
            AND satisfied_member.group_number = pg.group_number
      )
GROUP BY st.student_id, st.student_name, st.program_code, st.curriculum_label,
         ts.term_year, ts.season, ts.course_id, pg.group_number
ORDER BY st.student_id, pg.group_number;
\o

-- Q2. Unpassed curriculum requirements with no future section (including an
-- equivalent course). The recursive equivalence walk is bidirectional and
-- carries a path array so a future equivalence cycle cannot loop forever.
\o results/query_02.txt
\echo 'Q2: Curriculum courses with no future offering that block a student from graduation'
WITH RECURSIVE equivalence_edges(source_course_id, related_course_id) AS (
    SELECT lower_course_id, higher_course_id FROM course_equivalence
    UNION ALL
    SELECT higher_course_id, lower_course_id FROM course_equivalence
), equivalence_walk(source_course_id, related_course_id, path) AS (
    SELECT c.course_id, c.course_id, ARRAY[c.course_id]
    FROM course c
    UNION ALL
    SELECT walk.source_course_id,
           edge.related_course_id,
           walk.path || edge.related_course_id
    FROM equivalence_walk walk
    JOIN equivalence_edges edge
      ON edge.source_course_id = walk.related_course_id
    WHERE NOT edge.related_course_id = ANY(walk.path)
), equivalence_closure AS (
    SELECT DISTINCT source_course_id, related_course_id
    FROM equivalence_walk
), passed_courses AS (
    SELECT DISTINCT r.student_id, r.course_id
    FROM registration r
    WHERE r.registration_status = 'completed'
      AND r.grade >= 60
), current_enrollment AS (
    SELECT DISTINCT r.student_id, r.course_id
    FROM registration r
    JOIN term t
      ON t.term_year = r.term_year
     AND t.season = r.season
    WHERE r.registration_status = 'registered'
      AND DATE '2026-12-01' BETWEEN t.start_date AND t.end_date
), future_section_courses AS (
    SELECT DISTINCT s.course_id
    FROM section s
    JOIN term t
      ON t.term_year = s.term_year
     AND t.season = s.season
    WHERE t.start_date > DATE '2026-12-01'
), unmet_requirements AS (
    SELECT st.student_id,
           st.student_name,
           st.program_code,
           st.curriculum_label,
           cc.course_id,
           cc.course_version_label
    FROM student st
    JOIN curriculum_course cc
      ON cc.program_code = st.program_code
     AND cc.curriculum_label = st.curriculum_label
    WHERE NOT EXISTS (
        SELECT 1
        FROM equivalence_closure ec
        JOIN passed_courses passed
          ON passed.student_id = st.student_id
         AND passed.course_id = ec.related_course_id
        WHERE ec.source_course_id = cc.course_id
    )
      AND NOT EXISTS (
        SELECT 1
        FROM equivalence_closure ec
        JOIN current_enrollment current_r
          ON current_r.student_id = st.student_id
         AND current_r.course_id = ec.related_course_id
        WHERE ec.source_course_id = cc.course_id
    )
), blockers AS (
    SELECT unmet.*
    FROM unmet_requirements unmet
    WHERE NOT EXISTS (
        SELECT 1
        FROM equivalence_closure ec
        JOIN future_section_courses future_course
          ON future_course.course_id = ec.related_course_id
        WHERE ec.source_course_id = unmet.course_id
    )
)
SELECT b.course_id AS unavailable_course_id,
       cv.title AS unavailable_course,
       b.program_code || '-' || b.curriculum_label AS curriculum,
       string_agg(b.student_name, ', ' ORDER BY b.student_name) AS blocked_students,
       count(*) AS affected_student_count
FROM blockers b
JOIN course_version cv
  ON cv.course_id = b.course_id
 AND cv.course_version_label = b.course_version_label
GROUP BY b.course_id, cv.title, b.program_code, b.curriculum_label
ORDER BY b.course_id, curriculum;
\o

-- Q3. Room double bookings. Strict interval overlap detects partial overlaps
-- (a.start < b.end AND b.start < a.end), not only identical time slots.
\o results/query_03.txt
\echo 'Q3: Room and time double bookings'
SELECT a.term_year,
       a.season,
       a.building,
       a.room_number,
       a.day_of_week,
       GREATEST(a.start_time, b.start_time) AS overlap_starts,
       LEAST(a.end_time, b.end_time) AS overlap_ends,
       a.course_id AS course_a,
       a.section_number AS section_a,
       a.start_time AS course_a_starts,
       a.end_time AS course_a_ends,
       b.course_id AS course_b,
       b.section_number AS section_b,
       b.start_time AS course_b_starts,
       b.end_time AS course_b_ends
FROM section_meeting a
JOIN section_meeting b
  ON b.term_year = a.term_year
 AND b.season = a.season
 AND b.building = a.building
 AND b.room_number = a.room_number
 AND b.day_of_week = a.day_of_week
 AND (a.course_id, a.section_number) < (b.course_id, b.section_number)
 AND a.start_time < b.end_time
 AND b.start_time < a.end_time
ORDER BY a.term_year, a.season, a.building, a.room_number,
         a.day_of_week, overlap_starts, course_a, course_b;
\o

-- Q4. Requirement-availability outlook if course 14 (Requirements Engineering)
-- is cancelled. Compare the baseline with the schedule after removing that
-- course's future sections; an equivalent course remains an alternative if
-- available. This is an availability check, not a term-by-term graduation plan.
\o results/query_04.txt
\echo 'Q4: Students whose unmet requirements remain available if course 14 is cancelled'
WITH parameters AS (
    SELECT 14::integer AS cancelled_course_id
), equivalence_pairs AS (
    SELECT lower_course_id AS course_id, higher_course_id AS equivalent_course_id
    FROM course_equivalence
    UNION ALL
    SELECT higher_course_id, lower_course_id
    FROM course_equivalence
), passed_courses AS (
    SELECT DISTINCT student_id, course_id
    FROM registration
    WHERE registration_status = 'completed'
      AND grade >= 60
), future_offerings AS (
    SELECT DISTINCT s.course_id
    FROM section s
    JOIN term t
      ON t.term_year = s.term_year
     AND t.season = s.season
    WHERE t.start_date > DATE '2026-12-01'
), unmet_requirements AS (
    SELECT st.student_id,
           st.student_name,
           st.program_code,
           st.curriculum_label,
           cc.course_id,
           cv.title
    FROM student st
    JOIN curriculum_course cc
      ON cc.program_code = st.program_code
     AND cc.curriculum_label = st.curriculum_label
    JOIN course_version cv
      ON cv.course_id = cc.course_id
     AND cv.course_version_label = cc.course_version_label
    WHERE NOT EXISTS (
        SELECT 1
        FROM passed_courses p
        WHERE p.student_id = st.student_id
          AND (p.course_id = cc.course_id OR EXISTS (
              SELECT 1 FROM equivalence_pairs ep
              WHERE ep.course_id = cc.course_id
                AND ep.equivalent_course_id = p.course_id
          ))
    )
), baseline_blockers AS (
    SELECT u.student_id, u.course_id, u.title
    FROM unmet_requirements u
    WHERE NOT EXISTS (
        SELECT 1
        FROM future_offerings f
        WHERE f.course_id = u.course_id
           OR EXISTS (
               SELECT 1 FROM equivalence_pairs ep
               WHERE ep.course_id = u.course_id
                 AND ep.equivalent_course_id = f.course_id
           )
    )
), after_cancellation_blockers AS (
    SELECT u.student_id, u.course_id, u.title
    FROM unmet_requirements u
    CROSS JOIN parameters p
    WHERE NOT EXISTS (
        SELECT 1
        FROM future_offerings f
        WHERE f.course_id <> p.cancelled_course_id
          AND (f.course_id = u.course_id OR EXISTS (
              SELECT 1 FROM equivalence_pairs ep
              WHERE ep.course_id = u.course_id
                AND ep.equivalent_course_id = f.course_id
          ))
    )
), newly_blocked AS (
    SELECT student_id, course_id, title FROM after_cancellation_blockers
    EXCEPT
    SELECT student_id, course_id, title FROM baseline_blockers
), baseline_summary AS (
    SELECT student_id, string_agg(DISTINCT title, ', ' ORDER BY title) AS baseline_unavailable_requirements
    FROM baseline_blockers
    GROUP BY student_id
), cancellation_summary AS (
    SELECT student_id, string_agg(DISTINCT title, ', ' ORDER BY title) AS unavailable_after_cancellation
    FROM after_cancellation_blockers
    GROUP BY student_id
), new_block_summary AS (
    SELECT student_id, string_agg(DISTINCT title, ', ' ORDER BY title) AS newly_blocked_requirements
    FROM newly_blocked
    GROUP BY student_id
)
SELECT st.student_id,
       st.student_name,
       p.cancelled_course_id,
       cancel_cv.title AS cancelled_course,
       (cs.student_id IS NULL) AS all_unmet_requirements_still_available,
       COALESCE(bs.baseline_unavailable_requirements, 'none') AS blockers_before_cancellation,
       COALESCE(cs.unavailable_after_cancellation, 'none') AS blockers_after_cancellation,
       COALESCE(ns.newly_blocked_requirements, 'none') AS newly_blocked_by_cancellation
FROM student st
CROSS JOIN parameters p
JOIN course_version cancel_cv
  ON cancel_cv.course_id = p.cancelled_course_id
 AND cancel_cv.course_version_label = 'v1'
LEFT JOIN baseline_summary bs ON bs.student_id = st.student_id
LEFT JOIN cancellation_summary cs ON cs.student_id = st.student_id
LEFT JOIN new_block_summary ns ON ns.student_id = st.student_id
ORDER BY st.student_id;
\o

-- Q5. Attempts per student, including failed attempts, withdrawals and the
-- number of distinct courses for which a passing grade has been earned.
\o results/query_05.txt
\echo 'Q5: Student attempt summary'
SELECT st.student_id,
       st.student_name,
       count(r.student_id) AS total_attempts,
       count(r.student_id) FILTER (WHERE r.registration_status = 'completed') AS completed_attempts,
       count(r.student_id) FILTER (WHERE r.registration_status = 'completed' AND r.grade < 60) AS failed_attempts,
       count(r.student_id) FILTER (WHERE r.registration_status = 'withdrawn') AS withdrawals,
       count(DISTINCT r.course_id) FILTER (WHERE r.registration_status = 'completed' AND r.grade >= 60) AS courses_passed,
       max(r.grade) FILTER (WHERE r.registration_status = 'completed') AS best_completed_grade
FROM student st
LEFT JOIN registration r ON r.student_id = st.student_id
GROUP BY st.student_id, st.student_name
ORDER BY total_attempts DESC, st.student_id;
\o

-- Q6. Available seats for current and future sections. Withdrawn registrations
-- release their seat; registered and completed rows occupy one.
\o results/query_06.txt
\echo 'Q6: Open seats in current and future sections'
SELECT s.term_year,
       s.season,
       s.course_id,
       s.section_number,
       s.capacity,
       count(r.student_id) FILTER (WHERE r.registration_status <> 'withdrawn') AS occupied_seats,
       s.capacity - count(r.student_id) FILTER (WHERE r.registration_status <> 'withdrawn') AS open_seats
FROM section s
JOIN term t
  ON t.term_year = s.term_year
 AND t.season = s.season
LEFT JOIN registration r
  ON r.term_year = s.term_year
 AND r.season = s.season
 AND r.course_id = s.course_id
 AND r.section_number = s.section_number
WHERE t.end_date >= DATE '2026-12-01'
GROUP BY s.term_year, s.season, s.course_id, s.section_number, s.capacity
ORDER BY s.term_year, s.season, s.course_id, s.section_number;
\o

-- Q7. Instructor conflicts, also using interval overlap to catch partial
-- overlaps such as 09:00-10:30 versus 10:00-11:30.
\o results/query_07.txt
\echo 'Q7: Instructor double bookings'
SELECT a.term_year,
       a.season,
       sa.instructor_id,
       i.instructor_name,
       a.day_of_week,
       GREATEST(a.start_time, b.start_time) AS overlap_starts,
       LEAST(a.end_time, b.end_time) AS overlap_ends,
       a.course_id AS course_a,
       a.section_number AS section_a,
       b.course_id AS course_b,
       b.section_number AS section_b
FROM section_meeting a
JOIN section sa
  ON sa.term_year = a.term_year
 AND sa.season = a.season
 AND sa.course_id = a.course_id
 AND sa.section_number = a.section_number
JOIN section_meeting b
  ON b.term_year = a.term_year
 AND b.season = a.season
 AND b.day_of_week = a.day_of_week
 AND (a.course_id, a.section_number) < (b.course_id, b.section_number)
 AND a.start_time < b.end_time
 AND b.start_time < a.end_time
JOIN section sb
  ON sb.term_year = b.term_year
 AND sb.season = b.season
 AND sb.course_id = b.course_id
 AND sb.section_number = b.section_number
 AND sb.instructor_id = sa.instructor_id
JOIN instructor i ON i.instructor_id = sa.instructor_id
ORDER BY a.term_year, a.season, sa.instructor_id, a.day_of_week,
         overlap_starts, course_a, course_b;
\o

-- Q8. Equivalent courses represented in different curriculum versions.
-- The pair is stored once but displayed from both curriculum directions.
\o results/query_08.txt
\echo 'Q8: Equivalent courses across curriculum versions'
WITH equivalence_directions(course_id, equivalent_course_id) AS (
    SELECT lower_course_id, higher_course_id FROM course_equivalence
    UNION ALL
    SELECT higher_course_id, lower_course_id FROM course_equivalence
)
SELECT current_cc.program_code || '-' || current_cc.curriculum_label AS curriculum,
       current_cc.course_id,
       current_cv.course_code,
       current_cv.title AS curriculum_course,
       equivalent_cc.course_id AS equivalent_course_id,
       equivalent_cv.course_code AS equivalent_course_code,
       equivalent_cv.title AS equivalent_course,
       string_agg(DISTINCT equivalent_cc.program_code || '-' || equivalent_cc.curriculum_label,
                  ', ' ORDER BY equivalent_cc.program_code || '-' || equivalent_cc.curriculum_label) AS equivalent_is_in_curricula
FROM curriculum_course current_cc
JOIN course_version current_cv
  ON current_cv.course_id = current_cc.course_id
 AND current_cv.course_version_label = current_cc.course_version_label
JOIN equivalence_directions direction
  ON direction.course_id = current_cc.course_id
JOIN curriculum_course equivalent_cc
  ON equivalent_cc.course_id = direction.equivalent_course_id
JOIN course_version equivalent_cv
  ON equivalent_cv.course_id = equivalent_cc.course_id
 AND equivalent_cv.course_version_label = equivalent_cc.course_version_label
GROUP BY current_cc.program_code, current_cc.curriculum_label,
         current_cc.course_id, current_cv.course_code, current_cv.title,
         equivalent_cc.course_id, equivalent_cv.course_code, equivalent_cv.title
ORDER BY curriculum, current_cc.course_id, equivalent_cc.course_id;
\o

-- Q9. Students who are not registered for a selected section and have an
-- unsatisfied co-requisite group. A co-requisite is met by a course passed
-- before the target term (including a direct equivalent) or a non-withdrawn
-- registration in the same term. Groups are AND; members inside one group are OR.
\o results/query_09.txt
\echo 'Q9: Students missing co-requisites for Spring 2027 Software Engineering (course 9, section 1)'
WITH target_section AS (
    SELECT s.term_year, s.season, s.course_id, s.section_number,
           target_term.start_date AS target_term_start_date
    FROM section s
    JOIN term target_term
      ON target_term.term_year = s.term_year
     AND target_term.season = s.season
    WHERE s.term_year = 2027
      AND s.season = 'Spring'
      AND s.course_id = 9
      AND s.section_number = 1
), passed_courses AS (
    SELECT DISTINCT r.student_id, r.course_id,
           passed_term.end_date AS passed_term_end_date
    FROM registration r
    JOIN term passed_term
      ON passed_term.term_year = r.term_year
     AND passed_term.season = r.season
    WHERE r.registration_status = 'completed'
      AND r.grade >= 60
)
SELECT st.student_id,
       st.student_name,
       st.program_code || '-' || st.curriculum_label AS curriculum,
       pg.group_number AS missing_corequisite_group,
       string_agg(DISTINCT alt_cv.title, ' OR ' ORDER BY alt_cv.title) AS alternatives_not_passed_or_taken_this_term
FROM target_section ts
JOIN student st ON true
JOIN curriculum_course target_cc
  ON target_cc.program_code = st.program_code
 AND target_cc.curriculum_label = st.curriculum_label
 AND target_cc.course_id = ts.course_id
JOIN prerequisite_group pg
  ON pg.program_code = target_cc.program_code
 AND pg.curriculum_label = target_cc.curriculum_label
 AND pg.target_course_id = target_cc.course_id
 AND pg.target_course_version_label = target_cc.course_version_label
 AND pg.group_type = 'corequisite'
JOIN prerequisite_group_member pgm
  ON pgm.program_code = pg.program_code
 AND pgm.curriculum_label = pg.curriculum_label
 AND pgm.target_course_id = pg.target_course_id
 AND pgm.target_course_version_label = pg.target_course_version_label
 AND pgm.group_number = pg.group_number
JOIN course_version alt_cv
  ON alt_cv.course_id = pgm.member_course_id
 AND alt_cv.course_version_label = pgm.member_course_version_label
WHERE NOT EXISTS (
          SELECT 1 FROM registration already
          WHERE already.student_id = st.student_id
            AND already.term_year = ts.term_year AND already.season = ts.season
            AND already.course_id = ts.course_id AND already.section_number = ts.section_number
            AND already.registration_status <> 'withdrawn'
      )
  AND NOT EXISTS (
          SELECT 1
          FROM prerequisite_group_member satisfied_member
          WHERE satisfied_member.program_code = pg.program_code
            AND satisfied_member.curriculum_label = pg.curriculum_label
            AND satisfied_member.target_course_id = pg.target_course_id
            AND satisfied_member.target_course_version_label = pg.target_course_version_label
            AND satisfied_member.group_number = pg.group_number
            AND (
                EXISTS (
                    SELECT 1 FROM passed_courses passed
                    WHERE passed.student_id = st.student_id
                      AND passed.passed_term_end_date < ts.target_term_start_date
                      AND (passed.course_id = satisfied_member.member_course_id
                           OR EXISTS (
                               SELECT 1 FROM course_equivalence ce
                               WHERE (ce.lower_course_id = satisfied_member.member_course_id AND ce.higher_course_id = passed.course_id)
                                  OR (ce.higher_course_id = satisfied_member.member_course_id AND ce.lower_course_id = passed.course_id)
                           ))
                )
                OR EXISTS (
                    SELECT 1 FROM registration same_term
                    WHERE same_term.student_id = st.student_id
                      AND same_term.term_year = ts.term_year AND same_term.season = ts.season
                      AND same_term.registration_status <> 'withdrawn'
                      AND same_term.course_id = satisfied_member.member_course_id
                )
            )
      )
GROUP BY st.student_id, st.student_name, st.program_code, st.curriculum_label, pg.group_number
ORDER BY st.student_id, pg.group_number;
\o

-- Q10. Audit indirect prerequisite cycles. The schema rejects a direct
-- self-reference; this recursive query detects cycles of two or more courses.
\o results/query_10.txt
\echo 'Q10: Indirect prerequisite cycles (expected: no rows)'
WITH RECURSIVE prerequisite_edges AS (
    SELECT DISTINCT pg.program_code,
           pg.curriculum_label,
           pg.target_course_id,
           pgm.member_course_id
    FROM prerequisite_group pg
    JOIN prerequisite_group_member pgm
      ON pgm.program_code = pg.program_code
     AND pgm.curriculum_label = pg.curriculum_label
     AND pgm.target_course_id = pg.target_course_id
     AND pgm.target_course_version_label = pg.target_course_version_label
     AND pgm.group_number = pg.group_number
    WHERE pg.group_type = 'prerequisite'
), prerequisite_paths AS (
    SELECT program_code,
           curriculum_label,
           target_course_id AS start_course_id,
           member_course_id AS current_course_id,
           ARRAY[target_course_id, member_course_id] AS course_path
    FROM prerequisite_edges
    UNION ALL
    SELECT path.program_code,
           path.curriculum_label,
           path.start_course_id,
           edge.member_course_id,
           path.course_path || edge.member_course_id
    FROM prerequisite_paths path
    JOIN prerequisite_edges edge
      ON edge.program_code = path.program_code
     AND edge.curriculum_label = path.curriculum_label
     AND edge.target_course_id = path.current_course_id
    WHERE NOT edge.member_course_id = ANY(path.course_path)
), cycles AS (
    SELECT path.program_code,
           path.curriculum_label,
           path.course_path || edge.member_course_id AS cycle_path
    FROM prerequisite_paths path
    JOIN prerequisite_edges edge
      ON edge.program_code = path.program_code
     AND edge.curriculum_label = path.curriculum_label
     AND edge.target_course_id = path.current_course_id
    WHERE edge.member_course_id = ANY(path.course_path)
)
SELECT DISTINCT program_code || '-' || curriculum_label AS curriculum,
       array_to_string(cycle_path, ' -> ') AS cycle_path
FROM cycles
ORDER BY curriculum, cycle_path;
\o
