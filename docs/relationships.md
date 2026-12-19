# Relationships

Every relationship is described in two sentences, one from each side. "Must" means mandatory, "may" means optional. Cardinality is written as "one" or "one or more". A relationship that is many-to-many on both sides is resolved by an entity in the middle (marked below).

## The 16 relationships

**R1. Program and CurriculumVersion**
Each Program must have one or more CurriculumVersions. Each CurriculumVersion must belong to one Program.

**R2. Course and CourseVersion**
Each Course must have one or more CourseVersions. Each CourseVersion must belong to one Course.

**R3. CurriculumVersion and CurriculumCourse**
Each CurriculumVersion must include one or more CurriculumCourses. Each CurriculumCourse must belong to one CurriculumVersion.

**R4. CourseVersion and CurriculumCourse**
Each CourseVersion may be used by one or more CurriculumCourses. Each CurriculumCourse must use one CourseVersion.
*(R3 and R4 together make CurriculumVersion and CourseVersion many-to-many; CurriculumCourse resolves it.)*

**R5. CurriculumCourse and PrerequisiteGroup**
Each CurriculumCourse may have one or more PrerequisiteGroups. Each PrerequisiteGroup must belong to one CurriculumCourse.

**R6. PrerequisiteGroup and CurriculumCourse (members)**
Each PrerequisiteGroup must contain one or more CurriculumCourses. Each CurriculumCourse may be a member of one or more PrerequisiteGroups.
*(Many-to-many on both sides: becomes a membership table in the logical model. Members must belong to the same curriculum version as the rule, see B10.)*

**R7. Course and CourseEquivalence**
Each Course may take part in one or more CourseEquivalences. Each CourseEquivalence must link two different Courses.
*(CourseEquivalence resolves a many-to-many between Course and Course.)*

**R8. Term and Section**
Each Term may have one or more Sections. Each Section must belong to one Term.

**R9. Course and Section**
Each Course may be offered in one or more Sections. Each Section must be an offering of one Course.

**R10. Instructor and Section**
Each Instructor may teach one or more Sections. Each Section must be taught by one Instructor.

**R11. Section and SectionMeeting**
Each Section must have one or more SectionMeetings. Each SectionMeeting must belong to one Section.

**R12. Room and SectionMeeting**
Each Room may host one or more SectionMeetings. Each SectionMeeting must take place in one Room.

**R13. TimeSlot and SectionMeeting**
Each TimeSlot may be used by one or more SectionMeetings. Each SectionMeeting must occur in one TimeSlot.
*(R11, R12 and R13: SectionMeeting resolves the many-to-many between Section, Room and TimeSlot.)*

**R14. CurriculumVersion and Student**
Each CurriculumVersion may apply to one or more Students. Each Student must follow one CurriculumVersion.
*(The student's program is reached through the curriculum version, so there is no separate Program and Student relationship.)*

**R15. Student and Registration**
Each Student may have one or more Registrations. Each Registration must belong to one Student.

**R16. Section and Registration**
Each Section may have one or more Registrations. Each Registration must be for one Section.
*(R15 and R16: Registration resolves the many-to-many between Student and Section.)*

## Business rules that are not relationships

These cannot be drawn as a line between two entities. They become constraints, checks or queries later.

| # | Rule | Likely home |
|---|------|-------------|
| B1 | A room should not host two meetings in the same time slot in the same term. The brief asks for a query that finds such conflicts. | Double-booking query; deliberately not a UNIQUE constraint (see D13) |
| B2 | An instructor should not teach two meetings in the same time slot in the same term. | Double-booking query |
| B3 | Active registrations in a section cannot exceed its capacity, and the section capacity cannot exceed the capacity of any room used by its SectionMeetings. | Trigger plus query: the rule compares rows in different tables, so a PostgreSQL CHECK constraint alone cannot enforce it (see D14) |
| B4 | Prerequisite eligibility is satisfied only when every prerequisite group of the course (in the student's curriculum version) is satisfied by a course passed before the target term begins. The eligibility report identifies students who do not meet it; the registration trigger does not reject them on this rule. | Query |
| B5 | Co-requisite eligibility is satisfied by being registered in the same term or by having passed the course before. The eligibility report identifies students who do not meet it; the registration trigger does not reject them on this rule. | Query |
| B6 | A course counts as passed if some registration of it, or of an equivalent course, has a grade of 60 or more. | Query or view |
| B7 | A course equivalence links two different courses, and it works in both directions. | Check and query |
| B8 | A withdrawn registration has no grade and counts neither as failed nor as completed. | Check |
| B9 | A student can graduate when every required course of their curriculum version is passed, directly or through an equivalent. | Query |
| B10 | Every member of a prerequisite group must belong to the same curriculum version as the CurriculumCourse that owns the group. | Composite foreign key or check |
| B11 | Prerequisites must not form a cycle: a course cannot require itself, directly or through a chain. | Query or check |
| B12 | A section cannot have two meetings in the same time slot (this is what identifies a SectionMeeting). | Unique key |
| B13 | A student may register only in a section whose Course is included in that student's CurriculumVersion through CurriculumCourse, or is equivalent to a course included there. Equivalence works in both directions. | Registration trigger |
