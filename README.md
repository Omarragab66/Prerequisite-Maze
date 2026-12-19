# The Prerequisite Maze

> A PostgreSQL information-modeling project for university curricula, prerequisites, and timetables.

## Overview

Universities revise their curricula over time, but students must continue under the curriculum version they joined. **The Prerequisite Maze** models this situation while managing course offerings, registrations, grades, retakes, withdrawals, scheduling, and graduation blockers.

The project supports two programs and multiple curriculum versions. It demonstrates how a single section can serve students under different curricula while keeping each student's academic rules correct.

## Highlights

- Curriculum versions that remain attached to students from admission to graduation.
- Versioned course codes, titles, and credit hours.
- Prerequisite and co-requisite rules using **AND between groups** and **OR within each group**.
- Course equivalence across curriculum versions.
- Retakes, grades, and withdrawals with complete registration history.
- Sections with instructors, rooms, weekly meetings, and capacity checks.
- Detection of room and instructor timetable conflicts, including partially overlapping time intervals.
- Reporting queries for eligibility, unavailable requirements, cancellations, attempts, seats, equivalents, and prerequisite cycles.

## Technology

| Area | Tool |
|---|---|
| Database | PostgreSQL |
| SQL features | Constraints, triggers, recursive CTEs |
| Diagram | draw.io |
| Automation | Git Bash / Bash |

## Project Structure

```text
Prerequisite-Maze/
|
|-- database/
|   |-- 01_schema.sql          # Tables, constraints, indexes, and triggers
|   |-- schema_tests.sql       # Constraint and trigger checks
|   |-- 02_data.sql            # Sample data and awkward cases
|   `-- 03_queries.sql         # Management and audit queries
|
|-- diagrams/
|   |-- conceptual_er.drawio   # Editable conceptual ER diagram
|   |-- conceptual_er.png      # Conceptual ER diagram image
|   `-- logical_er.png         # Logical ER diagram image
|
|-- docs/                      # Analysis, design, and normalization documents
|
|-- results/                   # Saved loading log and query outputs
|
|-- run_all.sh                 # Runs the complete project in the right order
`-- README.md
```

## Prerequisites

Before running the project, make sure that:

1. PostgreSQL is installed and its server is running.
2. You know the password for your PostgreSQL user (normally `postgres`).
3. Git Bash is available on Windows, or Bash is available on Linux/macOS.

The script uses these defaults:

| Setting | Default |
|---|---|
| Host | `localhost` |
| Port | `5432` |
| User | `postgres` |
| Database | `prerequisite_maze` |

## Run the Project

Open **Git Bash** in the project folder, then run:

```bash
cd "/e/Level 4/Information Modelling/Prerequisite-Maze"
bash run_all.sh
```

The script asks for the PostgreSQL password once. It then performs the following steps:

1. Creates the database if it does not already exist.
2. Rebuilds the schema from `database/01_schema.sql`.
3. Runs `database/schema_tests.sql` on the empty schema.
4. Loads `database/02_data.sql`.
5. Runs all queries in `database/03_queries.sql`.
6. Saves the loading log and query outputs in `results/`.

> **Note:** Running the script rebuilds the project tables. Use the project database only for this project.

### Custom connection settings

If your PostgreSQL username or database name is different, pass them before the command:

```bash
PGUSER=your_user PGDATABASE=your_database bash run_all.sh
```

## Verify a Successful Run

Open `results/load_log.txt`. The final line should be:

```text
run_all.sh finished successfully
```

You should also find saved outputs from `query_01.txt` through `query_10.txt` in `results/`.

## Query Coverage

| Query | Management question answered |
|---|---|
| Q1 | Which students are blocked from a selected section by missing prerequisites? |
| Q2 | Which unpassed required courses have no future offering and block graduation? |
| Q3 | Which rooms are double booked? |
| Q4 | Which students still have every unmet requirement available after cancelling a course? This is an availability check, not a term-by-term graduation plan. |
| Q5 | How many attempts, failures, withdrawals, and passes does each student have? |
| Q6 | Which current and future sections have available seats? |
| Q7 | Which instructors are double booked? |
| Q8 | Which courses are equivalent across curriculum versions? |
| Q9 | Which students are missing a co-requisite for a selected section? |
| Q10 | Are there indirect prerequisite cycles? |

## Important Design Rules

- A passed course means a completed registration with a grade of **60 or higher**; for prerequisite checks, its term must end before the target term starts.
- A withdrawal remains in the history but does not occupy a seat or count as a completed attempt.
- A student may register only for a course in their curriculum, or for an equivalent course.
- Capacity is checked by triggers against both registrations and the capacity of every room used by the section.
- Room and instructor conflicts are intentionally **reported by queries**, not blocked by a unique constraint, so the project can demonstrate the required conflict-detection reports.
- Prerequisite and co-requisite eligibility is reported by queries; it is not rejected at registration time.

## Documentation Map

| Topic | Document |
|---|---|
| Business problem | `docs/business_description.md` |
| Client questions and assumptions | `docs/client_questions.md`, `docs/assumptions.md` |
| Entity and relationship analysis | `docs/entity_definitions.md`, `docs/relationships.md` |
| Design choices | `docs/design_decisions.md` |
| Logical model and 3NF proof | `docs/logical_model.md`, `docs/normalization.md` |
| Development issues and lessons | `docs/problems_log.md` |

## Sample Data Cases

The sample data deliberately includes:

- Students following older and newer curriculum versions.
- A failed course followed by a retake.
- Withdrawn registrations.
- Equivalent courses across curriculum versions.
- A full section and capacity validation.
- A room double booking.
- An instructor overlap with partially intersecting time slots.
- Courses with no future sections.

---

Built as an **Information Modelling** project using PostgreSQL.
