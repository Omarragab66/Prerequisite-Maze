# Problems Log

Started in Phase 1 and kept open until Phase 8. At least 5 real problems are required. Add each one when it happens, not at the end.

Fields for each entry:

- **What went wrong:** the symptom or the mistake.
- **Why it happened:** the cause.
- **How it was fixed:** the solution (or why it is still unsolved).
- **What was learned:** what we would do differently.

---

## Problem 1

- **Phase:** 3
- **What went wrong:** The first design left the handling of room and instructor double bookings as an open decision. That made it unclear whether Phase 5 should prevent conflicts with a UNIQUE constraint or retain them for the required query.
- **Why it happened:** The timetable has a real scheduling rule, but the project brief also requires a query that finds room-and-time double bookings. Treating both statements as a normal database constraint would make the required query return no deliberate conflict.
- **How it was fixed:** We decided to keep the term on Section, deliberately avoid a room/time/term UNIQUE constraint, and detect conflicts with a query. The sample data will include one intentional room conflict.
- **What was learned:** A business rule can be a reporting requirement rather than an enforcement constraint. Before selecting a key or constraint, check whether the brief needs invalid-looking data to exist so that a query can demonstrate detection.

## Problem 2

- **Phase:** 5
- **What went wrong:** B13 in the documents said a student could register only for a course directly included in their curriculum, but the registration trigger also accepts a course equivalent to one in that curriculum.
- **Why it happened:** The trigger was updated to support the Requirements Engineering / Systems Analysis equivalence case, but the corresponding explanation was not updated in all four documentation locations.
- **How it was fixed:** Updated the Registration definition, B13, D6, and the logical-model enforcement row to describe direct curriculum membership or equivalence in either direction.
- **What was learned:** Compare implemented behavior with every business-rule description whenever a trigger changes.

## Problem 3

- **Phase:** 5
- **What went wrong:** `schema_tests.sql` fails when run after the sample data has already been loaded.
- **Why it happened:** The test script uses fixture rows intended for a clean schema and is not designed to run on top of the populated Phase 6 data.
- **How it was fixed:** Keep the test script in the run order after schema creation and before loading sample data.
- **What was learned:** Test scripts need an explicit database-state precondition and a documented place in the run order.

## Problem 4

- **Phase:** 6
- **What went wrong:** Git Bash could not find `psql` because the PostgreSQL `bin` directory was not on `PATH`.
- **Why it happened:** The shell environment did not inherit the PostgreSQL command-line tool location.
- **How it was fixed:** `run_all.sh` searches the installed PostgreSQL `bin` directories when `psql` is absent from `PATH`.
- **What was learned:** A run script should handle the expected local tool-path setup instead of relying on one shell configuration.

## Problem 5

- **Phase:** 6 (found while preparing Phase 7)
- **What went wrong:** The sample time slots include Sunday 09:00–10:30 and 10:00–11:30, which overlap by 30 minutes.
- **Why it happened:** The schedule contains periods with different start and end times, so matching time-slot values for equality does not detect every real overlap.
- **How it was fixed:** The Phase 7 timetable-conflict queries compare intervals using `a.start_time < b.end_time AND b.start_time < a.end_time` on the same day and term.
- **What was learned:** Schedule conflicts must be checked as interval overlap, not only by equality of time-slot identifiers.

## Problem 6

- **Phase:** 7
- **What went wrong:** The first eligibility query reported only prerequisite groups. Although the model stored `corequisite` groups, no saved query demonstrated the same-term-or-already-passed rule; indirect prerequisite cycles also had no audit.
- **Why it happened:** The required query explicitly mentions prerequisites, which made the co-requisite and cycle rules easy to overlook during the first query pass.
- **How it was fixed:** Added a co-requisite eligibility query and a recursive prerequisite-cycle audit. The documentation now explicitly says eligibility is reported, while curriculum membership and capacity are the registration-time checks.
- **What was learned:** Every modeled rule needs a visible proof query or an enforcement constraint, and the documents must state which approach was chosen.
