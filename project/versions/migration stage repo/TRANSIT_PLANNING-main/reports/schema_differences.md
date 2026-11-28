# Differences between the logical model, the normalization report and the implemented database

Date: 2026-11-12. Prepared for ENSF 608 Group 12 by Yug Patel.

Sources compared:

| Short name | File | What it describes |
|---|---|---|
| Logical model | `docs/ITPMS_Logical_Model.docx` | 32 relations, before normalization |
| Normalization | `docs/ITPMS_Normalization.docx` | 34 relations after decisions D1 to D5 |
| Implementation | `src/database/schema/baseline_from_sqlserver.sql` | 34 tables, as built and tested |

The implementation was read from a database built with the baseline, not from the text of the file. The live Neon database was not read; run `tests/baseline_migrations/T01_structure_check.sql` there to confirm it matches.

Nothing in the implementation was changed to make the documents agree. Each row below is something for the team to decide.

## 1. The 34 relations

The three sources agree on which relations exist. The normalization report explains every step from 32 to 34:

- 32 relations in the logical model
- minus `VEHICLE_ACCESSIBILITY_FEATURE` (retired in D1)
- plus `FEATURE_TYPE` and `VEHICLE_FEATURE` (D1) and `POSTAL_AREA` (D5)
- equals 34.

| # | Table (implementation) | Logical model | Normalization |
|---|---|---|---|
| 1 | `app_user` | same | unchanged |
| 2 | `employee` | same | unchanged |
| 3 | `rider` | same | unchanged |
| 4 | `rider_accessibility_need` | same | unchanged |
| 5 | `planner` | same | unchanged |
| 6 | `inspector` | same | unchanged |
| 7 | `maintenance_worker` | same | unchanged |
| 8 | `community` | same | unchanged |
| 9 | `demographic` | same | unchanged |
| 10 | `transport_mode` | same | unchanged |
| 11 | `postal_area` | not present | new in D5 |
| 12 | `provider` | has City, Province | changed in D5 |
| 13 | `route` | same | unchanged |
| 14 | `stop` | same | unchanged |
| 15 | `route_serves_stop` | same | unchanged |
| 16 | `community_route_stop` | **named `COMMUNITY_STOP`** | **named `COMMUNITY_STOP`** |
| 17 | `schedule` | same | unchanged |
| 18 | `vehicle` | same | unchanged |
| 19 | `trip` | same | unchanged |
| 20 | `feature_type` | not present | new in D1 |
| 21 | `vehicle_feature` | `VEHICLE_ACCESSIBILITY_FEATURE` | replaces it in D1 |
| 22 | `stop_feature` | old key and columns | changed in D1 |
| 23 | `incident_report` | same columns | two CHECKs added in D3 |
| 24 | `inspection` | same | unchanged |
| 25 | `inspection_incident` | same | unchanged |
| 26 | `inspection_note` | same | unchanged |
| 27 | `maintenance_order` | has Inspection_Id, Finding_Number | changed in D4 |
| 28 | `inspection_finding` | has Feature_Stop_Id, Feature_Type, Feature_Name | changed in D2 and D4 |
| 29 | `planning_proposal` | same | unchanged |
| 30 | `evaluation` | same | unchanged |
| 31 | `evaluation_comment` | same | unchanged |
| 32 | `proposal_community` | same | unchanged |
| 33 | `proposal_route` | same | unchanged |
| 34 | `proposal_route_stop` | **named `PROPOSAL_STOP`** | **named `PROPOSAL_STOP`** |

## 2. Mismatches that need a decision

### 2.1 Names

| Item | Documents | Implementation | Note |
|---|---|---|---|
| Community-stop junction table | `COMMUNITY_STOP` | `community_route_stop` | The normalization report says all sources use the same names. This table and the next do not. |
| Proposal-stop junction table | `PROPOSAL_STOP` | `proposal_route_stop` | Same. |
| Community area column | `Area_m2` | `area` | The unit is no longer in the name. |
| Bus mode name | "Bus" | `'Local Bus'` | Allowed value in the CHECK on `transport_mode.mode_name`. |

### 2.2 Required in the logical model, optional in the implementation

These columns are `NOT NULL` in the logical model but allow `NULL` in the tables. The normalization report does not mention nullability.

| Table | Column |
|---|---|
| `rider` | `display_name` |
| `provider` | `contact_email`, `street`, `postal_code` |
| `stop` | `stop_type` |
| `vehicle` | `model_year`, `fuel_type` |
| `trip` | `vehicle_id` (allowed to be empty only while a trip is Scheduled or Cancelled; a CHECK enforces this) |
| `stop_feature` | `feature_condition` |
| `inspection` | `overall_condition` |
| `planning_proposal` | `description` |
| `evaluation` | `accessibility_score`, `estimated_cost`, `evaluation_result` |

### 2.3 Optional in the logical model, required in the implementation

| Table | Column | Note |
|---|---|---|
| `maintenance_order` | `maintenance_worker_id` | `NULL` in the logical model and not discussed in the normalization report; `NOT NULL` in the table (comment "V003: worker required"). |

### 2.4 `feature_type.is_accessibility`

| Source | How it appears |
|---|---|
| Normalization (D1) | An ordinary attribute of `FEATURE_TYPE`, next to `Category`. |
| Implementation | A virtual generated column: true exactly when `category = 'Accessibility'`. It is calculated when read and cannot be written. |

The implementation is the stricter one. If `Is_Accessibility` were stored next to `Category` and always followed it, that would be a transitive dependency inside `FEATURE_TYPE`. The report should say that it is derived, and section 7 of the report (derived attributes) is the natural place.

### 2.5 Rules in the implementation that no document states

All of these exist as constraints and are tested in `T02`. They are listed so the documents can mention them.

| Table | Rule |
|---|---|
| Many tables | Lists of allowed values (statuses, categories, types). Values are case-sensitive. |
| `app_user`, `incident_report`, `trip`, `maintenance_order` | Dates and times cannot be in the future. |
| `app_user`, `provider` | Email must look like an email address. |
| `postal_area` | Postal code must be in the form `A1A 1A1`, upper case; province must be a two-letter code. |
| `community`, `stop` | Latitude between -90 and 90, longitude between -180 and 180. |
| `trip` | Actual times must fit the status; arrival after departure. |
| `maintenance_order` | A completion date exactly when the status is Completed. |
| `stop_feature` | `quantity` defaults to 1 and must be at least 1. |
| Several foreign keys | `ON DELETE CASCADE` on subtype, weak-entity, multivalued and junction tables. |
| `inspection_incident` | An extra index on `incident_id`. |

### 2.6 Rules the documents state that the tables cannot enforce

These are cross-table rules. The normalization report already says they are checked by a trigger or a test query. No trigger exists yet; `T02` contains the test queries (R07 and R08).

| Rule | Source |
|---|---|
| An order linked to findings must target the stop of their inspection. | Normalization D4 |
| A finding's feature must be a feature the inspected stop actually has. | Normalization D2 |
| Employee subtypes are disjoint and total (an employee is exactly one of planner, inspector, maintenance worker). | ER diagram |

### 2.7 Derived attributes

The normalization report lists nine derived attributes that are calculated, not stored. The tables store none of them, which matches. So far only one has a view: `v_trip_delay` (version 3) for `Delay_Min`. Two still say "to be confirmed" in the report: the measurement method for `Walking_Distance` and the formula for `Population_Coverage`.

### 2.8 PostGIS

No table uses a PostGIS data type. Locations are `latitude` and `longitude` numbers, as in the logical model. PostGIS is installed on Neon and adds its own table `spatial_ref_sys` to `public`; that table is not one of the 34. The per-table baseline checks for the 34 tables by name, so that table is not counted by mistake. The single-file baseline still counts every table; a fix is proposed in `reports/proposed_fixes_for_ying.md`.

### 2.9 The migration log is not part of the data model

`meta.schema_history` is in its own schema and is not one of the 34 relations, so the logical model and the normalization report do not describe it, and they do not need to. Version 2 adds one column to it (`affected_objects`), a small marker table (`meta.migration_in_progress`), helper functions and one view, all in schema `meta`. Nothing in `public` changes: after versions 2 and 3 the 34 tables are still identical to the baseline (test `T01`).

Version 3 adds the view `public.v_trip_delay`. A view is not a relation of the logical model either; it is how the derived attribute `Delay_Min` is calculated.

## 3. What agrees

- All primary keys, including the 13 composite keys of the weak entities, the multivalued-attribute tables and the junction tables.
- All foreign keys and the relationships they represent, after D1 to D5.
- The six candidate keys the normalization report assumes (`Email`, `Employee_Number`, `Certification_Number`, `Mode_Name`, `Stop_Code`, `Fleet_Number`): each is a `UNIQUE` constraint. `feature_type.feature_name` (D1) is the seventh.
- Data types and lengths of every column that exists in both the logical model and the tables. The only detail is that the tables store dates and times to the whole second (`timestamp(0)`, `time(0)`).
- The two CHECKs of D3 and the one of D4, exactly as the report states them.
