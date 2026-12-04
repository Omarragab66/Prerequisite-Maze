# Entity Definitions

For each entity: what it is, what makes something **an instance** of it, and what makes **one instance different from another**. Attributes are conceptual (the final columns come in Phase 4). Numbers in brackets are the assumptions (A1 to A14) that shaped the entity.

## Summary

| # | Entity | One instance is |
|---|--------|-----------------|
| 1 | Program | one degree program |
| 2 | CurriculumVersion | one version of a program's curriculum |
| 3 | Course | one academic subject (permanent identity) |
| 4 | CourseVersion | one definition of a course (code, title, credit hours) |
| 5 | CurriculumCourse | one course version required by one curriculum version |
| 6 | PrerequisiteGroup | one rule group attached to a curriculum course |
| 7 | CourseEquivalence | one pair of courses that count as the same |
| 8 | Term | one academic term |
| 9 | Room | one physical room |
| 10 | TimeSlot | one weekly period (day, start, end) |
| 11 | Instructor | one teaching staff member |
| 12 | Section | one offering of a course in one term |
| 13 | SectionMeeting | one weekly meeting of a section |
| 14 | Student | one enrolled student |
| 15 | Registration | one attempt by one student in one section |

---

## 1. Program
- **What it is:** a degree the faculty offers (for example BSc Computer Science).
- **An instance is:** one degree program.
- **One instance differs from another by:** its program code (and name).
- **Key attributes:** code, name.

## 2. CurriculumVersion
- **What it is:** the list of courses and rules that defines a program during a period (for example the 2021 curriculum) [A3].
- **An instance is:** one version of one program's curriculum.
- **One instance differs from another by:** the program it belongs to plus its version label or start year.
- **Key attributes:** version label, start year.

## 3. Course
- **What it is:** an academic subject with a permanent identity that survives curriculum changes (for example "Databases") [A1].
- **An instance is:** one subject, regardless of how its code or title changed over time.
- **One instance differs from another by:** its permanent course identifier.
- **Key attributes:** course identifier.

## 4. CourseVersion
- **What it is:** the definition of a course in a given period: its code, title and credit hours [A1].
- **An instance is:** one definition of one course.
- **One instance differs from another by:** the course it belongs to plus its version label; two versions of one course differ in code, title or credit hours.
- **Key attributes:** code, title, credit hours, version label.

## 5. CurriculumCourse
- **What it is:** the fact that a curriculum version requires a particular course version. It carries the prerequisite rules of that course inside that curriculum [A3, A6, A13].
- **An instance is:** one course version inside one curriculum version.
- **One instance differs from another by:** the pair (curriculum version, course version).
- **Key attributes:** (curriculum version, course version).

## 6. PrerequisiteGroup
- **What it is:** one group in the prerequisite or co-requisite rule of a CurriculumCourse. All groups of a curriculum course must be satisfied (AND), and inside a group satisfying any one of its member CurriculumCourses is enough (OR) [A4, A5]. Members always belong to the same curriculum version as the rule, so a rule only points at courses that exist in that curriculum. Its type says whether it is a prerequisite (must be passed earlier) or a co-requisite (same term or passed before).
- **An instance is:** one group of alternative CurriculumCourses for one CurriculumCourse.
- **One instance differs from another by:** the curriculum course it belongs to plus its position (number) in that course's rule.
- **Key attributes:** group number, type (prerequisite or co-requisite).

## 7. CourseEquivalence
- **What it is:** a statement that two different courses count as the same for the purpose of passing, in both directions (typically an old course and the course that replaced it) [A7].
- **An instance is:** one pair of courses.
- **One instance differs from another by:** the pair of courses it links.
- **Key attributes:** the two courses.

## 8. Term
- **What it is:** one academic term. There are three per year: Fall, Spring and Summer [A14].
- **An instance is:** one term of one academic year (for example Fall 2026).
- **One instance differs from another by:** its year and season.
- **Key attributes:** year, season, start date, end date.

## 9. Room
- **What it is:** a physical room that can host class meetings.
- **An instance is:** one room.
- **One instance differs from another by:** its building and room number.
- **Key attributes:** building, room number, capacity.

## 10. TimeSlot
- **What it is:** a fixed weekly period taken from the faculty's list of periods [A11].
- **An instance is:** one day with one start time and one end time.
- **One instance differs from another by:** the combination of day, start time and end time.
- **Key attributes:** day of week, start time, end time.

## 11. Instructor
- **What it is:** a staff member who teaches sections.
- **An instance is:** one instructor.
- **One instance differs from another by:** the instructor identifier.
- **Key attributes:** name.

## 12. Section
- **What it is:** one offering of a course in one term, with an instructor and a capacity. Not every course is offered every term [A11, A12]. A section offers the course itself, not one course version, so one section can serve students of different curriculum versions (cross-listing). The code, title and credit hours a student sees come from the course version in that student's own curriculum.
- **An instance is:** one course offered in one term, taught by one instructor.
- **One instance differs from another by:** its term, its course and a section number (a course can have several sections in the same term).
- **Key attributes:** section number, capacity.

## 13. SectionMeeting
- **What it is:** one weekly class meeting of a section, held in a room during a time slot. A section can have several meetings in a week [A11].
- **An instance is:** one meeting of one section in one room at one time slot.
- **One instance differs from another by:** the section plus the time slot (a section cannot meet twice in the same slot).
- **Key attributes:** section, room, time slot.

## 14. Student
- **What it is:** a person admitted to a program under one curriculum version, who stays on that version until graduation [A2].
- **An instance is:** one student.
- **One instance differs from another by:** the student identifier.
- **Key attributes:** student identifier, name, admission year.

## 15. Registration
- **What it is:** one attempt by one student in one section. The section's course must either be included in the student's CurriculumVersion or be equivalent to a course included there; it records the status (registered, withdrawn, completed) and, once the term ends, the grade [A7, A8, A9, A10]. A retake is simply another registration.
- **An instance is:** one student's attempt in one section.
- **One instance differs from another by:** the pair (student, section). A student cannot register twice in the same section, but can register in several sections of the same course in different terms.
- **Key attributes:** status, grade (empty until a grade exists).

---

## Why Grade is an attribute and not an entity

There is exactly one result per attempt and it has no life of its own, so the grade is stored on the registration. Whether a course is "passed" is derived: some registration of that course has a grade of 60 or more, directly or through an equivalent course [A8, A10].

## Difficult cases and where the model handles them

| Case | How the model handles it |
|------|--------------------------|
| Student stays on the old curriculum | The student follows one curriculum version; rules come from the curriculum courses of that version. |
| Same course, different code or credit hours across versions | One course with several course versions. |
| Course dropped from the new curriculum | It simply has no curriculum course in the new version. |
| Course shared by several programs | Its course versions can be used by curriculum versions of different programs. |
| Student tries to register for a course outside their curriculum | Registration is allowed when the Section's Course appears in the student's CurriculumVersion through CurriculumCourse, or is equivalent to a course that appears there (B13). |
| Old course replaced by a new one | A course equivalence links them. |
| Retake after failing | Several registrations for the same course by the same student. |
| Withdrawal | Registration status "withdrawn", no grade, kept in the history. |
| "A and B" or "A or B" prerequisites | Prerequisite groups with member courses. |
| Section meets twice a week in different rooms | Several section meetings. |
| Course with no future sections | A required course with no section in a term that starts after today. |
