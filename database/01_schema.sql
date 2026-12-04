-- =====================================================================
-- The Prerequisite Maze: Curriculum and Timetable
-- 01_schema.sql  (Phase 5, PostgreSQL)
--
-- Matches docs/logical_model.md table by table.
-- Runs from scratch on an empty (or already used) database.
-- Run with:  psql -v ON_ERROR_STOP=1 -f database/01_schema.sql
--
-- Conventions: snake_case, natural composite keys, every constraint named
-- (pk_, fk_, uq_, ck_) so error messages are readable.
-- Deliberately NOT here: any UNIQUE on room/time/term (design decision D13).
-- =====================================================================

-- ---------------------------------------------------------------------
-- 0. Clean start
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS registration                CASCADE;
DROP TABLE IF EXISTS student                     CASCADE;
DROP TABLE IF EXISTS section_meeting             CASCADE;
DROP TABLE IF EXISTS section                     CASCADE;
DROP TABLE IF EXISTS instructor                  CASCADE;
DROP TABLE IF EXISTS time_slot                   CASCADE;
DROP TABLE IF EXISTS room                        CASCADE;
DROP TABLE IF EXISTS term                        CASCADE;
DROP TABLE IF EXISTS course_equivalence          CASCADE;
DROP TABLE IF EXISTS prerequisite_group_member   CASCADE;
DROP TABLE IF EXISTS prerequisite_group          CASCADE;
DROP TABLE IF EXISTS curriculum_course           CASCADE;
DROP TABLE IF EXISTS course_version              CASCADE;
DROP TABLE IF EXISTS course                      CASCADE;
DROP TABLE IF EXISTS curriculum_version          CASCADE;
DROP TABLE IF EXISTS program                     CASCADE;

DROP FUNCTION IF EXISTS trg_registration_check()         CASCADE;
DROP FUNCTION IF EXISTS trg_section_capacity_check()     CASCADE;
DROP FUNCTION IF EXISTS trg_section_meeting_room_check() CASCADE;
DROP FUNCTION IF EXISTS trg_room_capacity_check()        CASCADE;

-- ---------------------------------------------------------------------
-- 1. Curriculum and course catalogue
-- ---------------------------------------------------------------------
CREATE TABLE program (
    program_code  text PRIMARY KEY,
    program_name  text NOT NULL,
    CONSTRAINT uq_program_name UNIQUE (program_name)
);

CREATE TABLE curriculum_version (
    program_code      text    NOT NULL,
    curriculum_label  text    NOT NULL,
    start_year        integer NOT NULL,
    CONSTRAINT pk_curriculum_version PRIMARY KEY (program_code, curriculum_label),
    CONSTRAINT fk_curriculum_version_program
        FOREIGN KEY (program_code) REFERENCES program (program_code),
    CONSTRAINT uq_curriculum_version_start_year UNIQUE (program_code, start_year),
    CONSTRAINT ck_curriculum_version_year CHECK (start_year BETWEEN 1900 AND 2100)
);

CREATE TABLE course (
    course_id  integer PRIMARY KEY
);

CREATE TABLE course_version (
    course_id             integer NOT NULL,
    course_version_label  text    NOT NULL,
    course_code           text    NOT NULL,
    title                 text    NOT NULL,
    credit_hours          integer NOT NULL,
    CONSTRAINT pk_course_version PRIMARY KEY (course_id, course_version_label),
    CONSTRAINT fk_course_version_course
        FOREIGN KEY (course_id) REFERENCES course (course_id),
    CONSTRAINT ck_course_version_credits CHECK (credit_hours > 0)
);

-- A course version required by one curriculum version.
-- UQ (program, curriculum, course_id): one curriculum cannot contain two
-- versions of the same permanent course. It is also the target of the
-- registration trigger (B13) and keeps the rule joins simple.
CREATE TABLE curriculum_course (
    program_code          text    NOT NULL,
    curriculum_label      text    NOT NULL,
    course_id             integer NOT NULL,
    course_version_label  text    NOT NULL,
    CONSTRAINT pk_curriculum_course
        PRIMARY KEY (program_code, curriculum_label, course_id, course_version_label),
    CONSTRAINT fk_curriculum_course_curriculum
        FOREIGN KEY (program_code, curriculum_label)
        REFERENCES curriculum_version (program_code, curriculum_label),
    CONSTRAINT fk_curriculum_course_course_version
        FOREIGN KEY (course_id, course_version_label)
        REFERENCES course_version (course_id, course_version_label),
    CONSTRAINT uq_curriculum_course_one_version
        UNIQUE (program_code, curriculum_label, course_id)
);

-- One AND-group of the rule of a target course inside a curriculum.
CREATE TABLE prerequisite_group (
    program_code                 text    NOT NULL,
    curriculum_label             text    NOT NULL,
    target_course_id             integer NOT NULL,
    target_course_version_label  text    NOT NULL,
    group_number                 integer NOT NULL,
    group_type                   text    NOT NULL,
    CONSTRAINT pk_prerequisite_group
        PRIMARY KEY (program_code, curriculum_label, target_course_id,
                     target_course_version_label, group_number),
    CONSTRAINT fk_prerequisite_group_target
        FOREIGN KEY (program_code, curriculum_label, target_course_id,
                     target_course_version_label)
        REFERENCES curriculum_course (program_code, curriculum_label,
                                      course_id, course_version_label),
    CONSTRAINT ck_prerequisite_group_type
        CHECK (group_type IN ('prerequisite', 'corequisite')),
    CONSTRAINT ck_prerequisite_group_number CHECK (group_number > 0)
);

-- The OR-members of a group. The second FK reuses program_code and
-- curriculum_label, so a member MUST belong to the same curriculum
-- version as the target (rule B10, enforced by the database itself).
CREATE TABLE prerequisite_group_member (
    program_code                 text    NOT NULL,
    curriculum_label             text    NOT NULL,
    target_course_id             integer NOT NULL,
    target_course_version_label  text    NOT NULL,
    group_number                 integer NOT NULL,
    member_course_id             integer NOT NULL,
    member_course_version_label  text    NOT NULL,
    CONSTRAINT pk_prerequisite_group_member
        PRIMARY KEY (program_code, curriculum_label, target_course_id,
                     target_course_version_label, group_number,
                     member_course_id, member_course_version_label),
    CONSTRAINT fk_pgm_group
        FOREIGN KEY (program_code, curriculum_label, target_course_id,
                     target_course_version_label, group_number)
        REFERENCES prerequisite_group (program_code, curriculum_label,
                                       target_course_id,
                                       target_course_version_label, group_number),
    CONSTRAINT fk_pgm_member_curriculum_course
        FOREIGN KEY (program_code, curriculum_label,
                     member_course_id, member_course_version_label)
        REFERENCES curriculum_course (program_code, curriculum_label,
                                      course_id, course_version_label),
    -- direct self-requirement (a course requiring itself) is impossible (B11, simple case)
    CONSTRAINT ck_pgm_not_self CHECK (member_course_id <> target_course_id)
);

-- Undirected pair stored once: lower id first (B7, decision D5).
CREATE TABLE course_equivalence (
    lower_course_id   integer NOT NULL,
    higher_course_id  integer NOT NULL,
    CONSTRAINT pk_course_equivalence PRIMARY KEY (lower_course_id, higher_course_id),
    CONSTRAINT fk_course_equivalence_lower
        FOREIGN KEY (lower_course_id)  REFERENCES course (course_id),
    CONSTRAINT fk_course_equivalence_higher
        FOREIGN KEY (higher_course_id) REFERENCES course (course_id),
    CONSTRAINT ck_course_equivalence_order CHECK (lower_course_id < higher_course_id)
);

-- ---------------------------------------------------------------------
-- 2. Terms, rooms, time slots, instructors
-- ---------------------------------------------------------------------
CREATE TABLE term (
    term_year   integer NOT NULL,
    season      text    NOT NULL,
    start_date  date    NOT NULL,
    end_date    date    NOT NULL,
    CONSTRAINT pk_term PRIMARY KEY (term_year, season),
    CONSTRAINT ck_term_season CHECK (season IN ('Fall', 'Spring', 'Summer')),
    CONSTRAINT ck_term_dates  CHECK (start_date < end_date)
);

CREATE TABLE room (
    building     text    NOT NULL,
    room_number  text    NOT NULL,
    capacity     integer NOT NULL,
    CONSTRAINT pk_room PRIMARY KEY (building, room_number),
    CONSTRAINT ck_room_capacity CHECK (capacity > 0)
);

CREATE TABLE time_slot (
    day_of_week  text NOT NULL,
    start_time   time NOT NULL,
    end_time     time NOT NULL,
    CONSTRAINT pk_time_slot PRIMARY KEY (day_of_week, start_time, end_time),
    CONSTRAINT ck_time_slot_day
        CHECK (day_of_week IN ('Saturday', 'Sunday', 'Monday', 'Tuesday',
                               'Wednesday', 'Thursday', 'Friday')),
    CONSTRAINT ck_time_slot_duration CHECK (start_time < end_time)
);

CREATE TABLE instructor (
    instructor_id    integer PRIMARY KEY,
    instructor_name  text    NOT NULL
);

-- ---------------------------------------------------------------------
-- 3. Sections and their weekly meetings
-- ---------------------------------------------------------------------
CREATE TABLE section (
    term_year       integer NOT NULL,
    season          text    NOT NULL,
    course_id       integer NOT NULL,
    section_number  integer NOT NULL,
    instructor_id   integer NOT NULL,
    capacity        integer NOT NULL,
    CONSTRAINT pk_section PRIMARY KEY (term_year, season, course_id, section_number),
    CONSTRAINT fk_section_term
        FOREIGN KEY (term_year, season) REFERENCES term (term_year, season),
    CONSTRAINT fk_section_course
        FOREIGN KEY (course_id) REFERENCES course (course_id),
    CONSTRAINT fk_section_instructor
        FOREIGN KEY (instructor_id) REFERENCES instructor (instructor_id),
    CONSTRAINT ck_section_number   CHECK (section_number > 0),
    CONSTRAINT ck_section_capacity CHECK (capacity > 0)
);

-- No UNIQUE on (room, time slot, term): double bookings are DETECTED by
-- query, not prevented (D13). The PK still stops one section from meeting
-- twice in the same slot (B12).
CREATE TABLE section_meeting (
    term_year       integer NOT NULL,
    season          text    NOT NULL,
    course_id       integer NOT NULL,
    section_number  integer NOT NULL,
    day_of_week     text    NOT NULL,
    start_time      time    NOT NULL,
    end_time        time    NOT NULL,
    building        text    NOT NULL,
    room_number     text    NOT NULL,
    CONSTRAINT pk_section_meeting
        PRIMARY KEY (term_year, season, course_id, section_number,
                     day_of_week, start_time, end_time),
    CONSTRAINT fk_section_meeting_section
        FOREIGN KEY (term_year, season, course_id, section_number)
        REFERENCES section (term_year, season, course_id, section_number),
    CONSTRAINT fk_section_meeting_time_slot
        FOREIGN KEY (day_of_week, start_time, end_time)
        REFERENCES time_slot (day_of_week, start_time, end_time),
    CONSTRAINT fk_section_meeting_room
        FOREIGN KEY (building, room_number) REFERENCES room (building, room_number)
);

-- ---------------------------------------------------------------------
-- 4. Students and registrations
-- ---------------------------------------------------------------------
CREATE TABLE student (
    student_id        integer PRIMARY KEY,
    student_name      text    NOT NULL,
    admission_year    integer NOT NULL,
    program_code      text    NOT NULL,
    curriculum_label  text    NOT NULL,
    CONSTRAINT fk_student_curriculum
        FOREIGN KEY (program_code, curriculum_label)
        REFERENCES curriculum_version (program_code, curriculum_label),
    CONSTRAINT ck_student_admission_year CHECK (admission_year BETWEEN 1900 AND 2100)
);

CREATE TABLE registration (
    student_id           integer NOT NULL,
    term_year            integer NOT NULL,
    season               text    NOT NULL,
    course_id            integer NOT NULL,
    section_number       integer NOT NULL,
    registration_status  text    NOT NULL,
    grade                numeric(5,2),
    CONSTRAINT pk_registration
        PRIMARY KEY (student_id, term_year, season, course_id, section_number),
    CONSTRAINT fk_registration_student
        FOREIGN KEY (student_id) REFERENCES student (student_id),
    CONSTRAINT fk_registration_section
        FOREIGN KEY (term_year, season, course_id, section_number)
        REFERENCES section (term_year, season, course_id, section_number),
    CONSTRAINT ck_registration_status
        CHECK (registration_status IN ('registered', 'withdrawn', 'completed')),
    CONSTRAINT ck_registration_grade_range
        CHECK (grade IS NULL OR grade BETWEEN 0 AND 100),
    -- B8 / A9 / A10: only a completed attempt has a grade.
    -- A withdrawn attempt has none; a running attempt has none yet.
    CONSTRAINT ck_registration_status_grade
        CHECK ((registration_status = 'completed' AND grade IS NOT NULL)
            OR (registration_status IN ('registered', 'withdrawn') AND grade IS NULL))
);

-- Helpful indexes for the FK paths the queries will use a lot.
CREATE INDEX ix_registration_section ON registration (term_year, season, course_id, section_number);
CREATE INDEX ix_registration_student_course ON registration (student_id, course_id);
CREATE INDEX ix_section_meeting_room ON section_meeting (building, room_number, day_of_week, start_time, end_time);
CREATE INDEX ix_section_instructor ON section (instructor_id);

-- ---------------------------------------------------------------------
-- 5. Triggers (rules that compare rows of different tables)
-- ---------------------------------------------------------------------

-- 5.1  On registration insert/update:
--      (a) B13: the section's course must be in the student's own curriculum
--          (or be equivalent to a course in it)
--      (b) B3 : non-withdrawn registrations <= section capacity
--      Withdrawn rows free the seat. Registered AND completed rows occupy it.
CREATE FUNCTION trg_registration_check() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_capacity integer;
    v_taken    integer;
BEGIN
    -- (a) curriculum check (B13): the section's course must be in the student's
    --     curriculum, OR be an equivalent of a course that is in it. The second
    --     case lets a student on the old curriculum take the course that
    --     replaced an old required course.
    IF NOT EXISTS (
        SELECT 1
        FROM student s
        JOIN curriculum_course cc
          ON cc.program_code     = s.program_code
         AND cc.curriculum_label = s.curriculum_label
        WHERE s.student_id = NEW.student_id
          AND (   cc.course_id = NEW.course_id
               OR EXISTS (SELECT 1 FROM course_equivalence ce
                          WHERE (ce.lower_course_id  = cc.course_id AND ce.higher_course_id = NEW.course_id)
                             OR (ce.higher_course_id = cc.course_id AND ce.lower_course_id  = NEW.course_id)))
    ) THEN
        RAISE EXCEPTION
            'Student % cannot register for course %: it is neither in the student''s curriculum nor equivalent to a course in it (B13)',
            NEW.student_id, NEW.course_id
            USING ERRCODE = 'check_violation';
    END IF;

    -- (b) capacity check. Lock the section row so two sessions cannot
    --     take the last seat at the same time.
    IF NEW.registration_status <> 'withdrawn' THEN
        SELECT capacity INTO v_capacity
        FROM section
        WHERE term_year = NEW.term_year AND season = NEW.season
          AND course_id = NEW.course_id AND section_number = NEW.section_number
        FOR UPDATE;

        SELECT count(*) INTO v_taken
        FROM registration r
        WHERE r.term_year = NEW.term_year AND r.season = NEW.season
          AND r.course_id = NEW.course_id AND r.section_number = NEW.section_number
          AND r.registration_status <> 'withdrawn'
          AND r.student_id <> NEW.student_id;      -- do not count the row being written

        IF v_taken + 1 > v_capacity THEN
            RAISE EXCEPTION
                'Section %-% course % #% is full (capacity %)',
                NEW.term_year, NEW.season, NEW.course_id, NEW.section_number, v_capacity
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_registration_check
BEFORE INSERT OR UPDATE ON registration
FOR EACH ROW EXECUTE FUNCTION trg_registration_check();

-- 5.2  On section update of capacity:
--      new capacity must still hold the current registrations
--      and must not exceed the smallest room used by its meetings.
CREATE FUNCTION trg_section_capacity_check() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_taken    integer;
    v_min_room integer;
BEGIN
    SELECT count(*) INTO v_taken
    FROM registration r
    WHERE r.term_year = NEW.term_year AND r.season = NEW.season
      AND r.course_id = NEW.course_id AND r.section_number = NEW.section_number
      AND r.registration_status <> 'withdrawn';

    IF NEW.capacity < v_taken THEN
        RAISE EXCEPTION
            'Cannot set capacity % : section already has % active registrations',
            NEW.capacity, v_taken
            USING ERRCODE = 'check_violation';
    END IF;

    SELECT min(rm.capacity) INTO v_min_room
    FROM section_meeting sm
    JOIN room rm ON rm.building = sm.building AND rm.room_number = sm.room_number
    WHERE sm.term_year = NEW.term_year AND sm.season = NEW.season
      AND sm.course_id = NEW.course_id AND sm.section_number = NEW.section_number;

    IF v_min_room IS NOT NULL AND NEW.capacity > v_min_room THEN
        RAISE EXCEPTION
            'Cannot set capacity % : smallest room used by the section holds only %',
            NEW.capacity, v_min_room
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_section_capacity_check
BEFORE UPDATE OF capacity ON section
FOR EACH ROW EXECUTE FUNCTION trg_section_capacity_check();

-- 5.3  On section_meeting insert/update:
--      the section capacity must fit in the chosen room.
CREATE FUNCTION trg_section_meeting_room_check() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_sec_cap  integer;
    v_room_cap integer;
BEGIN
    SELECT capacity INTO v_sec_cap
    FROM section
    WHERE term_year = NEW.term_year AND season = NEW.season
      AND course_id = NEW.course_id AND section_number = NEW.section_number;

    SELECT capacity INTO v_room_cap
    FROM room
    WHERE building = NEW.building AND room_number = NEW.room_number;

    IF v_sec_cap > v_room_cap THEN
        RAISE EXCEPTION
            'Room %-% holds % but the section capacity is %',
            NEW.building, NEW.room_number, v_room_cap, v_sec_cap
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_section_meeting_room_check
BEFORE INSERT OR UPDATE ON section_meeting
FOR EACH ROW EXECUTE FUNCTION trg_section_meeting_room_check();

-- 5.4  On room update of capacity:
--      a room cannot shrink below the capacity of a section that meets in it.
CREATE FUNCTION trg_room_capacity_check() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_max_sec integer;
BEGIN
    SELECT max(s.capacity) INTO v_max_sec
    FROM section_meeting sm
    JOIN section s
      ON s.term_year = sm.term_year AND s.season = sm.season
     AND s.course_id = sm.course_id AND s.section_number = sm.section_number
    WHERE sm.building = NEW.building AND sm.room_number = NEW.room_number;

    IF v_max_sec IS NOT NULL AND NEW.capacity < v_max_sec THEN
        RAISE EXCEPTION
            'Room %-% cannot shrink to %: a section with capacity % meets there',
            NEW.building, NEW.room_number, NEW.capacity, v_max_sec
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_room_capacity_check
BEFORE UPDATE OF capacity ON room
FOR EACH ROW EXECUTE FUNCTION trg_room_capacity_check();
