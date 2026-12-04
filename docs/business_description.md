# Business Description: The Prerequisite Maze

## 1. The organization and the problem

A university faculty offers several **programs** (degrees). Each program is defined by a **curriculum**: the list of courses a student must pass to graduate. The faculty revises each curriculum every few years, so a program can have several **curriculum versions** (for example 2021 and 2024).

The key difficulty is that **a student stays on the curriculum version they entered with**. A student admitted in 2021 follows the 2021 curriculum until graduation, while a student admitted in 2024 follows the 2024 one. Both groups study at the same time, in the same terms and sometimes in the same classrooms, but under different rules.

Courses are linked to each other in a web of rules, which is why the problem is called a maze:

- **Prerequisite:** a course that must be passed before another one can be taken.
- **Co-requisite:** a course that must either be taken in the same term as another course or have been passed previously.
- **Equivalent:** a course in one curriculum version that counts as a course in another version.

Prerequisite chains can be long (A before B before C before D), so a single course that is missing or cancelled can block many students.

## 2. Courses and curriculum versions

- A course is an academic subject (for example "Databases"). Across curriculum versions the same course can change its code, title, credit hours or prerequisites, or be replaced by a different course that counts as its equivalent.
- Each curriculum version lists the courses it requires and, for each of them, its own prerequisite and co-requisite rules.
- A program has one or more curriculum versions; a course can be used by more than one program.

## 3. Terms, sections and the timetable
 
- The faculty runs three academic **terms** per year: Fall, Spring and Summer. In each term it opens **sections** of courses. Not every course is offered every term.
- Sections are published at least one term ahead. A **future section** is a section that belongs to a term whose start date is after today's date.
- A **section** is one offering of a course in one term. It has an instructor, a room, one or more weekly time slots, and a maximum capacity.
- Scheduling constraints: a room cannot host two sections at the same time, and an instructor cannot teach two sections at the same time.

## 4. Students, registration and grades

- A student is admitted to a program under a specific curriculum version.
- Each term the student **registers** in sections. The database enforces curriculum membership and available capacity at registration time; prerequisite and co-requisite eligibility is evaluated by the reporting queries so the faculty can see exactly what is missing before it makes a registration decision.
- A student can **withdraw** from a section.
- At the end of a term each registration ends with a result. A student who fails (or withdraws) may **retake** the course in a later term, so one student can have several registrations for the same course. The history must be kept.

## 5. What management needs to ask

The system should be able to answer questions such as:

1. Which students cannot register in section S because a prerequisite is missing?
2. Which required courses have no future sections and therefore block graduation for some students?
3. Where are rooms or instructors double booked?
4. If course X is cancelled, which students can still graduate?
5. How many attempts has each student used for each course?
6. Which sections are full and which still have seats?

## 6. Scope

**In scope:** curriculum versions, courses, prerequisite/co-requisite/equivalence rules, terms, sections, rooms, time slots, instructors, students, registrations, grades, retakes, withdrawals.

**Out of scope:** tuition and payments, attendance, exam schedules, student contact details beyond identification, user accounts and permissions.
