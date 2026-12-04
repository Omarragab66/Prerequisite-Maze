# Sources and Tools

## Purpose

This document records external materials and tools consulted while producing the project. They were used to understand PostgreSQL features and create the diagram; the business rules, data model, SQL, sample data, and written explanations were tailored to this project and checked by running the scripts locally.

## Course material

| Source | How it was used |
|---|---|
| *The Prerequisite Maze: Project Plan* (course brief supplied by the instructor) | Defined the required scope, deliverables, phases, minimum query count, and required reporting questions. |

## Technical references

| Source | How it was used |
|---|---|
| [PostgreSQL documentation: CREATE TRIGGER](https://www.postgresql.org/docs/current/sql-createtrigger.html) | Checked the syntax and behavior of row-level `BEFORE` triggers used for registration and capacity rules. |
| [PostgreSQL documentation: WITH queries](https://www.postgresql.org/docs/current/queries-with.html) | Checked recursive CTE concepts used for equivalence traversal and prerequisite-cycle auditing. |
| [PostgreSQL documentation: constraints](https://www.postgresql.org/docs/current/ddl-constraints.html) | Checked appropriate use of primary keys, foreign keys, unique constraints, and `CHECK` constraints. |
| [draw.io documentation](https://www.drawio.com/docs/manual/) | Used as a reference for creating and exporting the E-R diagrams. |

## Tools used

| Tool | Contribution |
|---|---|
| PostgreSQL / `psql` | Created, tested, loaded, and queried the database. |
| draw.io | Created the editable conceptual E-R diagram and exported image files. |
| Git Bash | Ran `run_all.sh` and automated the reproducible build order. |
| Codex | Assisted with drafting, review, formatting, and checking; all output was inspected and executed locally before inclusion. |

## Academic integrity statement

I understand the model, constraints, triggers, and queries in this repository and can explain why each is present. The cited references were used for understanding and syntax confirmation, not copied as a substitute for the project work.
