# Constraint tests

ENSF 608, Group 12. Constraint tests: Javier Rios and Tirth Parmar

## Files

- `ITPMS_constraint_tests.sql`: 146 tests, one block per test.
- `TestCases.xlsx`: each test with its input, expected result, actual result and pass/fail.

## What is tested

- tables tests: valid row, the primary key, every foreign key and one CHECK.
- Result: 146 of 146 passed (Neon dev, 24 Nov 2026).

## How each test works

`BEGIN`, `INSERT`, `ROLLBACK`.
`OVERRIDING SYSTEM VALUE` was used mainly for pk constraints.

## Limitation

The tests were run on the empty schema (version 4), before the data was loaded. After the seed files are loaded they are not reproducible as they are: some test values (for example the transport mode `'Ferry'`) already exist in the data and break the UNIQUE rules in the setup. Tests results recorded in V004

## AI use

AI used for repetitive task for creating tests. `app_user` used as the example to follow a pattern.
