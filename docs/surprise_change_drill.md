# Surprise Change Drill

This drill prepares for likely changes raised during the discussion. For each request, the impact is identified **before** changing the database.

## Change 1: Add electives and a minimum credit-hour rule

**New rule:** A student may choose from elective courses, but must pass at least two electives and complete at least 132 credit hours to graduate.

### Impact before implementation

| Area | Required change |
|---|---|
| Entities | Add `RequirementGroup` for a set of alternatives. `CurriculumCourse` becomes a member of a required or elective group. |
| Relationships | CurriculumVersion has one or more RequirementGroups; each group has one or more CurriculumCourses. |
| Tables | Add `requirement_group`; add a membership table such as `requirement_group_course`. Store a group rule such as `minimum_courses_required`. |
| Existing tables | `curriculum_course` would no longer mean only “required”; it needs a requirement classification or must be linked through the new membership table. |
| Queries | Graduation queries must total passed credit hours and verify that the elective group minimum is met. |
| Documentation | Update assumptions A13, entity definitions, relationships, logical model, normalization, design decisions, sample data, and results. |

### Reasoning

The current model deliberately treats every `curriculum_course` as required and ignores credit-hour totals. Adding electives changes the graduation definition, so it must be modeled explicitly rather than handled with a comment or a hard-coded query.

## Change 2: Allow several instructors to teach one section

**New rule:** A section can have a lead instructor and one or more co-instructors. No instructor may teach overlapping meetings.

### Impact before implementation

| Area | Required change |
|---|---|
| Entities | No new core business entity is needed; the existing Section-Instructor relationship changes from one-to-many to many-to-many. |
| Relationships | Replace “each Section must be taught by one Instructor” with “each Section must be taught by one or more Instructors.” |
| Tables | Remove `instructor_id` from `section`; add `section_instructor` with the section key, `instructor_id`, and optionally `teaching_role`. |
| Constraints and queries | Update the instructor-conflict query to join through `section_instructor`. Add a key to prevent the same instructor being assigned twice to one section. |
| Sample data | Add at least one co-taught section and rerun the conflict report. |
| Documentation | Update R10, the conceptual diagram, logical model, normalization example, data dictionary, and design decision D7 or its replacement. |

### Reasoning

Putting multiple instructor IDs in one `section` row would violate first normal form. An associative table preserves 3NF and allows a role for each teaching assignment.

## Change 3: Permit a student to move to a newer curriculum

**New rule:** A student may move from an old curriculum version to a newer one, and the faculty must keep the effective-date history.

### Impact before implementation

| Area | Required change |
|---|---|
| Entities | Add `StudentCurriculumHistory`, representing one period in which a student follows one curriculum version. |
| Relationships | Student has one or more curriculum-history records; CurriculumVersion applies to zero or more history records. |
| Tables | Move `program_code` and `curriculum_label` out of `student` into `student_curriculum_history(student_id, program_code, curriculum_label, effective_from, effective_to)`. |
| Constraints | Ensure dates are valid, a student has at most one current curriculum, and two history periods for the same student do not overlap. |
| Triggers and queries | Registration must use the curriculum active for the registration term. Eligibility and graduation queries need an explicit rule about whether prior passed courses transfer automatically. |
| Documentation | Update assumption A2, R14, the E-R diagram, logical model, design decision D9, sample data, tests, and all reports that join Student directly to CurriculumVersion. |

### Reasoning

The current direct foreign key on `student` is correct only because the project assumes no curriculum changes. A history table is necessary to preserve past decisions and avoid overwriting the student's previous academic context.

## Discussion checklist

For any new rule, I will first state:

1. Which assumption changes.
2. Which entities and relationships change.
3. Which tables, keys, constraints, triggers, and queries change.
4. Which sample data and saved results must be regenerated.
5. Whether the change affects 3NF or historical accuracy.
