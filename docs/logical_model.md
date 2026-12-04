# Logical Model (3NF)

This is the Phase 4 relational design for PostgreSQL. Names use `snake_case`; `PK` marks a primary-key column, `FK` marks a foreign-key column, and `UQ` marks an additional candidate key. Composite keys are written in the order used by their foreign keys.

The design keeps the natural identifiers from the conceptual E-R diagram. That makes the curriculum-scoped prerequisite rule enforceable with foreign keys instead of relying on application code.

## Relational notation

```text
PROGRAM(
  program_code PK,
  program_name UQ
)

CURRICULUM_VERSION(
  program_code PK FK -> PROGRAM.program_code,
  curriculum_label PK,
  start_year,
  UQ (program_code, start_year)
)

COURSE(
  course_id PK
)

COURSE_VERSION(
  course_id PK FK -> COURSE.course_id,
  course_version_label PK,
  course_code,
  title,
  credit_hours
)

CURRICULUM_COURSE(
  program_code PK,
  curriculum_label PK,
  course_id PK,
  course_version_label PK,
  FK (program_code, curriculum_label)
     -> CURRICULUM_VERSION(program_code, curriculum_label),
  FK (course_id, course_version_label)
     -> COURSE_VERSION(course_id, course_version_label),
  UQ (program_code, curriculum_label, course_id)
)

PREREQUISITE_GROUP(
  program_code PK,
  curriculum_label PK,
  target_course_id PK,
  target_course_version_label PK,
  group_number PK,
  group_type,
  FK (program_code, curriculum_label, target_course_id, target_course_version_label)
     -> CURRICULUM_COURSE(program_code, curriculum_label, course_id, course_version_label)
)

PREREQUISITE_GROUP_MEMBER(
  program_code PK,
  curriculum_label PK,
  target_course_id PK,
  target_course_version_label PK,
  group_number PK,
  member_course_id PK,
  member_course_version_label PK,
  FK (program_code, curriculum_label, target_course_id,
      target_course_version_label, group_number)
     -> PREREQUISITE_GROUP(program_code, curriculum_label, target_course_id,
                           target_course_version_label, group_number),
  FK (program_code, curriculum_label, member_course_id,
      member_course_version_label)
     -> CURRICULUM_COURSE(program_code, curriculum_label, course_id,
                          course_version_label)
)

COURSE_EQUIVALENCE(
  lower_course_id PK FK -> COURSE.course_id,
  higher_course_id PK FK -> COURSE.course_id
)

TERM(
  term_year PK,
  season PK,
  start_date,
  end_date
)

ROOM(
  building PK,
  room_number PK,
  capacity
)

TIME_SLOT(
  day_of_week PK,
  start_time PK,
  end_time PK
)

INSTRUCTOR(
  instructor_id PK,
  instructor_name
)

SECTION(
  term_year PK,
  season PK,
  course_id PK FK -> COURSE.course_id,
  section_number PK,
  instructor_id FK -> INSTRUCTOR.instructor_id,
  capacity,
  FK (term_year, season) -> TERM(term_year, season)
)

SECTION_MEETING(
  term_year PK,
  season PK,
  course_id PK,
  section_number PK,
  day_of_week PK,
  start_time PK,
  end_time PK,
  building,
  room_number,
  FK (term_year, season, course_id, section_number)
     -> SECTION(term_year, season, course_id, section_number),
  FK (day_of_week, start_time, end_time)
     -> TIME_SLOT(day_of_week, start_time, end_time),
  FK (building, room_number) -> ROOM(building, room_number)
)

STUDENT(
  student_id PK,
  student_name,
  admission_year,
  program_code,
  curriculum_label,
  FK (program_code, curriculum_label)
     -> CURRICULUM_VERSION(program_code, curriculum_label)
)

REGISTRATION(
  student_id PK FK -> STUDENT.student_id,
  term_year PK,
  season PK,
  course_id PK,
  section_number PK,
  registration_status,
  grade,
  FK (term_year, season, course_id, section_number)
     -> SECTION(term_year, season, course_id, section_number)
)
```

## Data dictionary

| Table | Purpose and non-key columns |
|---|---|
| `program` | Degree program. `program_name` is its readable name. |
| `curriculum_version` | One version of a program's curriculum. `start_year` identifies when it begins. |
| `course` | Permanent academic-subject identity; it has no descriptive attributes that change with a curriculum. |
| `course_version` | A versioned catalogue definition of a course. `course_code`, `title`, and `credit_hours` belong here. |
| `curriculum_course` | A course version required by a particular curriculum. The candidate key ending in `course_id` stops one curriculum from containing two versions of the same permanent course. |
| `prerequisite_group` | One AND-group for a target curriculum course. `group_number` orders groups only within that target; `group_type` is `prerequisite` or `corequisite`. |
| `prerequisite_group_member` | The OR-members of one group. Its shared curriculum columns make B10 enforceable: a member cannot come from another curriculum version. |
| `course_equivalence` | One undirected pair of equivalent, different courses. The two columns use a fixed order. |
| `term` | One Fall, Spring, or Summer term. `start_date` and `end_date` define its dates. |
| `room` | A physical room. `capacity` is the maximum number of students it can hold. |
| `time_slot` | One weekly fixed period. It is identified by day, start time, and end time. |
| `instructor` | One teaching staff member. `instructor_name` is descriptive. |
| `section` | One offering of a course in a term. It holds its instructor and advertised capacity. |
| `section_meeting` | One weekly meeting for a section, with a room and a fixed time slot. |
| `student` | An enrolled student and the curriculum version they follow. |
| `registration` | One student's attempt in one section. `registration_status` records `registered`, `withdrawn`, or `completed`; `grade` is nullable until a result exists. |

## Keys, constraints, and enforcement plan

| Rule | Logical enforcement in Phase 5 |
|---|---|
| Course equivalence is undirected and cannot link a course to itself (B7). | `CHECK (lower_course_id < higher_course_id)` plus the composite primary key. |
| A term has valid dates and a fixed season (A14). | `CHECK (start_date < end_date)` and a season check for `Fall`, `Spring`, or `Summer`. |
| A room and a section have positive capacities. A course version has positive credit hours. | Row-level `CHECK` constraints. |
| A time slot has a positive duration. | `CHECK (start_time < end_time)`. |
| A section has at most one meeting in one time slot (B12). | The `section_meeting` primary key includes the complete section identifier and the complete time-slot identifier. |
| A withdrawn registration has no grade; a completed registration has a grade from 0 through 100 (B8, A10). | Status and grade `CHECK` constraints. |
| Every prerequisite member belongs to the owning curriculum version (B10). | The composite foreign key from `prerequisite_group_member` to `curriculum_course`. |
| A student registers only for a course in their own curriculum or a course equivalent to one there (B13). | Registration trigger that joins Student, Section, and CurriculumCourse, then checks `course_equivalence` in either direction. |
| Prerequisites, co-requisites, passed courses, graduation, and cycles (B4-B6, B9, B11). | Phase 7 eligibility and cycle-audit queries; recursive CTEs where traversal is required. Eligibility is reported rather than rejected by a registration trigger. |
| Capacity (B3). | Trigger functions, because the rule compares `section`, `registration`, `section_meeting`, and `room`. |
| Room and instructor double bookings (B1-B2). | Detection queries only. No room/time/term unique constraint is added, so the required room-conflict query can return the deliberate sample-data conflict. |

## Why the model is in 3NF

Every relation has facts about one key, the whole key, and nothing but the key:

- Course catalogue facts are separated from the permanent `course` identity and from curriculum membership.
- Program and instructor names are stored once, rather than repeated in curriculum, section, or registration rows.
- `section_meeting` contains only the assignment of an already-defined section to an already-defined room and time slot; room capacity and time values remain in their own relations.
- The many-to-many prerequisite membership is isolated in `prerequisite_group_member`; it has no non-key facts.
- `registration` records only facts about a particular student-section attempt. Grade-derived concepts such as `passed` are not stored.

No non-key attribute depends on another non-key attribute, and the composite identifiers contain no partial dependencies. The normalization walkthrough is in [normalization.md](normalization.md).

## 3NF audit by relation

| Relation | Determinant of its non-key facts | 3NF check |
|---|---|---|
| `program` | `program_code` (and candidate key `program_name`) | The name describes one program only. |
| `curriculum_version` | `(program_code, curriculum_label)` | `start_year` describes that version, not another non-key attribute. |
| `course` | `course_id` | It has no non-key attributes. |
| `course_version` | `(course_id, course_version_label)` | Code, title, and credits describe that one version. |
| `curriculum_course` | Its full four-column key | It has no non-key attributes. |
| `prerequisite_group` | Its full target-course and group key | `group_type` describes that one group. |
| `prerequisite_group_member` | Its full group-and-member key | It has no non-key attributes. |
| `course_equivalence` | The ordered pair of courses | It has no non-key attributes. |
| `term` | `(term_year, season)` | The two dates describe one term. |
| `room` | `(building, room_number)` | Capacity describes one physical room. |
| `time_slot` | `(day_of_week, start_time, end_time)` | It has no non-key attributes. |
| `instructor` | `instructor_id` | Name describes one instructor. |
| `section` | `(term_year, season, course_id, section_number)` | Instructor and capacity describe one offering. |
| `section_meeting` | Its section-and-time-slot key | The room reference depends on the full key; room capacity and other room facts are not stored here. |
| `student` | `student_id` | Name, admission year, and curriculum reference describe one student. |
| `registration` | Its student-and-section key | Status and grade describe one attempt. |
