# Design Decisions

Each decision lists what we chose, why, the alternatives we rejected and why, and what would change if the client (or instructor) changes the rule. References: A = assumption in `assumptions.md`, R = relationship in `relationships.md`, B = business rule.

---

## D1. Separate Course from CourseVersion [A1, R2]

**Decision:** a Course is a permanent subject; its code, title and credit hours live in CourseVersion.

**Why:** the curriculum changes every few years and the same subject can change code, title or credit hours. Students must keep the history of what they passed.

**Rejected:**
- *One Course record per code:* a renamed course would look like a brand-new course and the link to the old results would be lost.
- *Version columns inside Course (code_2021, code_2024, ...):* does not scale to a third version and leaves empty columns.

**If this changes:** if the client says a changed code means a new course, CourseVersion disappears and the code goes back into Course.

## D2. CurriculumCourse as the link between a curriculum and a course version [A3, A6, A13, R3, R4]

**Decision:** an associative entity CurriculumCourse (curriculum version, course version) that carries the prerequisite rules.

**Why:** a curriculum version uses many course versions and a course version can be used by several curriculum versions (and programs). The rules belong to the course *inside a specific curriculum*, not to the course alone.

**Rejected:**
- *Plain many-to-many with no entity:* nowhere to attach the rules.
- *A curriculum_version column on CourseVersion:* a course version could belong to only one curriculum, which blocks shared courses.

**If this changes:** if rules were the same in every curriculum, they could move to CourseVersion.

## D3. Prerequisites as groups of alternatives (AND of ORs) [A4, A5, R5, R6, B10, B11]

**Decision:** each CurriculumCourse has zero or more PrerequisiteGroups. All groups must be satisfied (AND); inside a group any one member is enough (OR). Members are CurriculumCourses of the same curriculum version.

**Why:** it expresses "A", "A and B", "A or B" and "(A or B) and C" with one structure, and the rule can only point at courses that exist in that curriculum (B10).

**Rejected:**
- *A single prerequisite column:* cannot express AND/OR.
- *Plain list of required courses (AND only):* cannot express alternatives.
- *A text expression such as "(A or B) and C":* cannot be checked by foreign keys or joined in a query.
- *Members as Course (not CurriculumCourse):* allows a rule that points at a course missing from the curriculum.

**If this changes:** a prerequisite from outside the curriculum would need the members to point at Course again.

## D4. Co-requisite is a type of group, not its own entity [A5]

**Decision:** PrerequisiteGroup has a type (prerequisite or co-requisite).

**Why:** both are "a set of alternatives that must be satisfied"; only the test differs (passed earlier, or same term / passed earlier).

**Rejected:** a separate Corequisite entity with the same shape, which duplicates structure and queries.

## D5. Equivalence links two Courses, stored once [A7, R7]

**Decision:** CourseEquivalence links two different Courses. A pair is stored once and treated as working in both directions (B7).

**Why:** passing is recorded per Course (through Registration and Section), so the equivalence lives at the same level. Two versions of the *same* course need no equivalence because they are the same course.

**Rejected:**
- *Equivalence between CourseVersions:* the "different curriculum versions" condition cannot be enforced (one version can belong to several curriculums) and passing would need an extra translation step.
- *Storing both directions (A to B and B to A):* duplicates data and can become inconsistent.

**Implementation note (Phase 5):** store the pair in a fixed order (a CHECK that the first course id is smaller than the second) with a UNIQUE on the pair. This stops a course being linked to itself and stops the reverse pair being stored.

**If this changes:** if equivalence must apply only to specific versions, the two links move from Course to CourseVersion.

## D6. Section offers a Course, not a CourseVersion [A11, R9]

**Decision:** a Section is an offering of the Course itself. The code, title and credit hours a student sees come from the course version in that student's own curriculum. A student is eligible to register if that Course appears in the student's CurriculumVersion through CurriculumCourse, or is equivalent to a course that appears there (B13). Equivalence works in both directions.

**Why:** one real class can serve students of different curriculum versions (cross-listing).

**Rejected:** *Section linked to CourseVersion:* a class attended by both cohorts would need one section per code, with the same room, time and instructor. Those sections would look like double bookings (B1) and the capacity would be split between them.

**If this changes:** if every code needs separate sections, R9 moves from Course to CourseVersion; nothing else changes.

## D7. SectionMeeting for the weekly schedule [A11, R11, R12, R13]

**Decision:** a Section has one or more SectionMeetings; each meeting has one room and one time slot.

**Why:** a section can meet several times a week, possibly in different rooms.

**Rejected:** *room and time slot as columns of Section:* allows one meeting only.

## D8. Registration is one attempt, and retakes are new registrations [A8, A9, A10, R15, R16]

**Decision:** one Registration per student per section, with a status (registered, withdrawn, completed) and a nullable grade. A retake is another registration of the same course.

**Why:** the full history is kept and unlimited retakes need no special structure. A withdrawal is only a status with no grade, and counts neither as failed nor as completed (B8).

**Rejected:**
- *One record per student per course with an attempt counter:* loses the term and grade of earlier attempts.
- *A separate Grade entity:* each attempt has exactly one result, so a second entity adds a join with no benefit.

## D9. A student is attached to a CurriculumVersion, not directly to a Program [A2, R14]

**Decision:** Student follows exactly one CurriculumVersion; the program is reached through it.

**Why:** the rules a student follows are those of their entry curriculum, and the curriculum version already knows its program, so a second link would be redundant.

**Rejected:**
- *Student linked to Program only:* the curriculum would have to be guessed from the admission year.
- *A history table to allow switching curriculum:* not needed because students never switch (A2).

**If this changes:** if switching is allowed, add a history entity (student, curriculum version, from, to).

## D10. "Passed" is derived, never stored [A8, A10, B6]

**Decision:** a course counts as passed when some registration of it, or of an equivalent course, has a grade of 60 or more.

**Why:** a stored flag could disagree with the grades after a correction or a retake.

**Rejected:** a `passed` column on Registration or Student.

## D11. Graduation uses required courses only [A13, B9]

**Decision:** a student can graduate when every required course of their curriculum version is passed, directly or through an equivalent. Credit hour totals and electives are ignored.

**Rejected:** credit hour totals and elective rules, which the brief does not ask for and which would add entities with no matching query.

## D12. Terms, "today" and future sections [A14]

**Decision:** Term has a start date and end date. A future section belongs to a term whose start date is after today.

**Why:** the query for required courses with no future sections needs a clear definition. For repeatable results, the queries will use a fixed "today" date that the sample data is built around. The exact date is chosen in Phase 6 and written in the data script and the README.

---

## D13. Detect double bookings; do not prevent them [B1, B2]

**Decision:** keep Term on Section, not SectionMeeting, and do not add a UNIQUE constraint that prevents room or instructor double bookings. The database will detect both types with queries; the sample data will contain one deliberate room double booking.

**Why:** the brief explicitly requires a query that finds room-and-time double bookings. Preventing them would make that query permanently empty and would remove the awkward case needed to demonstrate it.

**Rejected:**
- *Repeat term on SectionMeeting and use a composite foreign key plus UNIQUE:* it duplicates a fact that already belongs to Section and prevents the required conflict from existing.
- *Store the term only on SectionMeeting:* it makes the timetable less faithful to the business fact that an offering belongs to one term.

**Implementation note (Phase 5):** use `Section -> Term` when joining the double-booking query. The schema will still use keys and checks for facts local to a row; it intentionally will not use a room/time/term uniqueness constraint.

## D14. Enforce capacity with triggers, not CHECK constraints [A12, B3]

**Decision:** enforce both capacity rules with PostgreSQL trigger functions: registrations with status `registered` or `completed` must not exceed `Section.capacity`, and `Section.capacity` must not exceed the capacity of any room assigned through SectionMeeting. `withdrawn` registrations do not occupy seats.

**Why:** PostgreSQL CHECK constraints can inspect only the row being written; B3 compares Section, Registration, SectionMeeting and Room. A trigger can re-check the rule when any of those tables changes.

**Rejected:**
- *A CHECK constraint on Section:* it cannot look up rooms or registrations in other tables.
- *Copy room capacity or registration count into Section:* it creates duplicated values that can become inconsistent.

**Implementation note (Phase 5):** the schema uses `BEFORE INSERT OR UPDATE` on `registration`; the trigger checks capacity for both `registered` and `completed` rows and excludes `withdrawn` rows. It also checks section-capacity updates, section-meeting inserts/updates, and room-capacity updates with `BEFORE` triggers. No `AFTER` or `DELETE` capacity trigger is used.

## D15. Keep the prerequisite eligibility check as a query [B4]

**Decision:** do not reject a registration in a trigger just because a prerequisite or co-requisite group is missing. Use the Phase 7 eligibility queries to identify students who are blocked from a selected section and to state the missing rule type.

**Why:** the required query must report who is blocked and which prerequisite is missing. Keeping both eligibility checks as queries makes the reason visible for each student while the registration trigger continues to enforce curriculum membership (including equivalence) and capacity.

**Rejected:** enforcing prerequisite eligibility in the registration trigger, which would reject the registration before the required blocked-student query can report the missing prerequisite.
