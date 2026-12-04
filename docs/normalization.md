# Normalization to 3NF

The two raw forms below are deliberately realistic reports, not proposed database tables. Repeating groups and report-only values are removed before the final schema is chosen.

## 1. Student transcript: UNF to 3NF

### UNF: one student with a repeating attempt group

```text
STUDENT_TRANSCRIPT_UNF(
  student_id, student_name, admission_year,
  program_code, program_name, curriculum_label, curriculum_start_year,
  {
    term_year, season,
    course_id, course_version_label, course_code, course_title, credit_hours,
    section_number, instructor_id, instructor_name,
    registration_status, grade
  }
)
```

The braces mean that one student row contains zero or many course attempts. It is not in 1NF because the attempt group is repeating.

### 1NF: one row per student attempt

```text
TRANSCRIPT_ATTEMPT_1NF(
  student_id, term_year, season, course_id, section_number,
  student_name, admission_year,
  program_code, program_name, curriculum_label, curriculum_start_year,
  course_version_label, course_code, course_title, credit_hours,
  instructor_id, instructor_name,
  registration_status, grade
)
PK = (student_id, term_year, season, course_id, section_number)
```

All values are now atomic, but the row still repeats student, program, course-version, and instructor details for every attempt.

Relevant functional dependencies include:

```text
student_id -> student_name, admission_year, program_code, curriculum_label
program_code -> program_name
(program_code, curriculum_label) -> curriculum_start_year
(program_code, curriculum_label, course_id) -> course_version_label
(course_id, course_version_label) -> course_code, course_title, credit_hours
instructor_id -> instructor_name
(term_year, season, course_id, section_number) -> instructor_id
(student_id, term_year, season, course_id, section_number) -> registration_status, grade
```

The dependency `(program_code, curriculum_label, course_id) -> course_version_label` follows from the candidate key on `CURRICULUM_COURSE`: one curriculum contains at most one version of a permanent course. It explains why the curriculum-course link identifies which course version that curriculum uses.

### 2NF: remove partial dependencies on the attempt key

The attempt relation keeps only facts about the full student-section key. Facts depending only on `student_id` or only on the section identifier are separated.

```text
REGISTRATION_2NF(student_id, term_year, season, course_id, section_number,
                 registration_status, grade)
STUDENT_2NF(student_id, student_name, admission_year,
            program_code, curriculum_label)
SECTION_2NF(term_year, season, course_id, section_number, instructor_id)
COURSE_VERSION_2NF(course_id, course_version_label,
                   course_code, course_title, credit_hours)
```

This removes the partial dependencies, but `STUDENT_2NF` still has the transitive dependency from `program_code` to `program_name` when the name is retained in the report, and `SECTION_2NF` still reaches instructor name through `instructor_id`.

### 3NF: remove transitive dependencies and preserve curriculum membership

```text
PROGRAM(program_code, program_name)
CURRICULUM_VERSION(program_code, curriculum_label, start_year)
STUDENT(student_id, student_name, admission_year, program_code, curriculum_label)
COURSE(course_id)
COURSE_VERSION(course_id, course_version_label, course_code, title, credit_hours)
CURRICULUM_COURSE(program_code, curriculum_label, course_id, course_version_label)
TERM(term_year, season, start_date, end_date)
INSTRUCTOR(instructor_id, instructor_name)
SECTION(term_year, season, course_id, section_number, instructor_id, capacity)
REGISTRATION(student_id, term_year, season, course_id, section_number,
             registration_status, grade)
```

`program_name` is now determined only by `program_code`; `instructor_name` only by `instructor_id`; and course catalogue facts only by a course-version key. `CURRICULUM_COURSE` is necessary because the course version shown to a student is determined by their curriculum, not by their registration row.

## 2. Section timetable: UNF to 3NF

### UNF: one term with nested sections and meetings

```text
TERM_TIMETABLE_UNF(
  term_year, season, start_date, end_date,
  {
    course_id, section_number, section_capacity,
    instructor_id, instructor_name,
    {
      day_of_week, start_time, end_time,
      building, room_number, room_capacity
    }
  }
)
```

A term contains many sections, and a section contains many weekly meetings. Both brace-delimited sets are repeating groups, so the form is unnormalized.

### 1NF: one row per section meeting

```text
TIMETABLE_MEETING_1NF(
  term_year, season, start_date, end_date,
  course_id, section_number, section_capacity,
  instructor_id, instructor_name,
  day_of_week, start_time, end_time,
  building, room_number, room_capacity
)
PK = (term_year, season, course_id, section_number,
      day_of_week, start_time, end_time)
```

The key identifies one meeting, but the term dates, section facts, instructor name, and room capacity repeat for every meeting.

Relevant functional dependencies are:

```text
(term_year, season) -> start_date, end_date
(term_year, season, course_id, section_number) -> instructor_id, section_capacity
instructor_id -> instructor_name
(building, room_number) -> room_capacity
(day_of_week, start_time, end_time) -> one fixed time-slot definition
```

### 2NF: remove partial dependencies on the meeting key

```text
TERM_2NF(term_year, season, start_date, end_date)
SECTION_2NF(term_year, season, course_id, section_number,
            instructor_id, section_capacity)
ROOM_2NF(building, room_number, room_capacity)
TIME_SLOT_2NF(day_of_week, start_time, end_time)
SECTION_MEETING_2NF(term_year, season, course_id, section_number,
                    day_of_week, start_time, end_time,
                    building, room_number)
```

The facts that depend only on a term, section, room, or time slot have left the composite meeting relation. `instructor_name` still depends transitively on `instructor_id` and is removed in the next step.

### 3NF: separate the instructor and retain only foreign keys in the meeting

```text
TERM(term_year, season, start_date, end_date)
INSTRUCTOR(instructor_id, instructor_name)
SECTION(term_year, season, course_id, section_number,
        instructor_id, capacity)
ROOM(building, room_number, capacity)
TIME_SLOT(day_of_week, start_time, end_time)
SECTION_MEETING(term_year, season, course_id, section_number,
                day_of_week, start_time, end_time,
                building, room_number)
```

The `section_meeting` relation now has only foreign-key values that describe one assignment of a section to a room and fixed time slot. It stores neither instructor name nor room capacity, so changes to either value occur once. The room/time conflict rule is intentionally a query rather than a unique constraint, matching the project requirement.

## Result

Both raw forms produce relations where each non-key attribute depends on the key, the whole key, and nothing but the key. The final relation names, keys, and foreign keys are consolidated in [logical_model.md](logical_model.md).
