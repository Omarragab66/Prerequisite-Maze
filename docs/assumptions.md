# Assumptions

Used where the client has not answered. Each assumption matches the question with the same number in `client_questions.md`.

| # | Answers | Assumption | Effect on the model |
|---|---------|------------|---------------------|
| A1 | Q1 | A course has one permanent identity. Its code, title and credit hours belong to a version of that course, so they can differ between curriculum versions. | Separate the course itself from its versions. |
| A2 | Q2 | A student never changes curriculum version; they graduate under the version they were admitted with. | The curriculum version is attached to the student. |
| A3 | Q3 | A course can be used by several programs; a curriculum version belongs to exactly one program. | Many-to-many link between curriculum versions and courses. |
| A4 | Q4 | A prerequisite rule is a set of groups. All groups must be satisfied (AND), and inside a group passing any one course is enough (OR). | The rule needs groups and members, not one column. |
| A5 | Q5 | A prerequisite means the course was **passed in a term that ended before the target term starts**. A co-requisite means taken in the same term or already passed before that term. | Pass result is derived from grades and term dates; co-requisites are a separate rule type. |
| A6 | Q6 | Prerequisite and co-requisite rules belong to a course inside a specific curriculum version, and a student is checked against their own version's rules. | Rules hang on the link between curriculum version and course. |
| A7 | Q7 | An equivalence links two different courses (typically an old course and the course that replaced it), many-to-many is allowed, and it works in both directions. Passing one counts as passing the other. | Dedicated equivalence entity between courses. |
| A8 | Q8 | Retakes are unlimited. Every attempt is its own registration and stays in the history. A course counts as passed if any attempt passed. | One student can have many registrations for the same course. |
| A9 | Q9 | A withdrawal is a status on the registration, with no grade, and it stays in the history. It counts neither as a failed attempt nor as a completed attempt. No withdrawal deadline is modeled. | Registration has a status (registered, withdrawn, completed). |
| A10 | Q10 | Grades are numeric from 0 to 100 and the pass mark is 60. A registration may have no grade yet. | Grade is nullable; passed/failed is derived from it. |
| A11 | Q11 | Time slots come from a fixed list (day, start time, end time). A section can meet several times a week. A section has exactly one instructor. | Time slot entity plus a section meeting linking section, room and slot. |
| A12 | Q12 | Capacity is set on the section and cannot exceed the capacity of any room used by its meetings. No overbooking and no waiting list. | Capacity is a section attribute with a check against the room. |
| A13 | Q13 | A student can graduate when every required course of their curriculum version is passed, directly or through an equivalent. Credit hour totals and electives are ignored. | Graduation queries only need the required-course list per curriculum version. |
| A14 | Q14 | Three terms a year (Fall, Spring, Summer). Sections are published at least one term ahead, and a "future section" is one in a term that starts after today. | Term has a start date and end date. |

## Notes

- These are working assumptions. If the instructor changes one of them during the discussion, we state which entities, relationships and tables change before touching the database.
- Assumptions that change the structure the most: A1, A4, A7, A8 and A11.
