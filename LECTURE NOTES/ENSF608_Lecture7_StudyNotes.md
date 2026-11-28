# ENSF 608 — Lecture 7: Conceptual-to-Logical Mapping
### Full Study Notes (Beginner → Job-Ready)

This lecture is where everything from the last five lectures finally comes together. You now have the full toolkit: ER diagrams (Lectures 3–5) and logical model vocabulary — attributes, keys, tuples, schemas (Lecture 6). Lecture 7 teaches you the **exact, step-by-step procedure** for turning one into the other. This is arguably the single most practically useful lecture in the course so far — it's a repeatable recipe you'll use on every database design task you ever do.

---

## 1. General Principles First (The "Rules of Good Mapping")

Before the step-by-step method, the lecture gives four guiding principles to keep in mind throughout the whole mapping process:

1. **Try to keep the number of tables low.** Don't create a new table for every little thing if it's not necessary — more tables mean more complexity to manage and more joins needed to answer questions later.
2. **Get rid of optional, non-relevant elements.** If something in the conceptual model doesn't actually add value to the working system, don't carry it forward mechanically just because it was drawn.
3. **Avoid reference dependencies where possible.** Keep relationships between tables as simple and necessary as they need to be — don't create unnecessary chains of foreign keys.
4. **Control integrity and restrictions.** Carry forward (and enforce) the business, null, domain, and reference rules from Lecture 6 as you build each table.

**The one rule to memorize immediately:** *For M:N (many-to-many) relationships, you always create a new table.* This is mentioned right up front because it's the single most common transformation you'll do, and it comes up again and again below.

---

## 2. The Three Relationship Types — How Each One Maps

This is the theoretical foundation the whole lecture builds on. Recall the three relationship types from Lecture 4's cardinality discussion — here's exactly how each one becomes real tables.

### 2.1 One-to-One (1:1)
**Definition:** One record in Entity A relates to only one record in Entity B.
- **Example:** One Employee manages one Department.

**How to map it:** Place the primary key of one entity as a **foreign key** in the other table. (Or, if participation is total on *both* sides — meaning every instance of both entities must always be linked — you can even **merge them into a single table**, since they always exist together anyway.)

### 2.2 One-to-Many (1:N)
**Definition:** One record in Entity A relates to multiple records in Entity B, but each record in Entity B relates to only one record in Entity A.
- **Example:** One Department has many Employees.

**How to map it:** Take the primary key from the **"one" side** (Department) and add it as a **foreign key column on the "many" side** (Employee). This matches exactly what you saw in Lecture 6's `COMPONENT` table — `PRODUCT_ID#` sits on the "many" side (many components can belong to one product).

### 2.3 Many-to-Many (M:N)
**Definition:** Multiple records in Entity A relate to multiple records in Entity B.
- **Example:** Employees work in multiple Departments (and each Department has multiple Employees).

**How to map it:** Create a **new junction table** (also called an **associative table** or **join table**). Give this new table foreign keys pointing to *both* original entities.

**Why you can't avoid this one:** with 1:1 and 1:N, you can always squeeze a foreign key onto one side of the relationship because one side only ever points to a single row. But with M:N, there's no single "one" side to put a foreign key on — a normal column can't hold multiple values at once (remember, only a *multivalued* conceptual attribute could do that, and even those get their own table — see Section 6). A junction table solves this by giving every individual **pairing** of A and B its own row.

**Direct link to Lecture 6:** this is exactly the `checkouts` table pattern from the library example — it exists purely to connect `users` and `books`, and it can also carry extra data of its own (like `checkout_date`), just as the lecture noted relationships can have their own attributes.

---

## 3. The Full Worked Example: Rocket Manufacturing (Extended)

The lecture uses an extended version of the Rocket Manufacturing ER diagram from Lecture 3 — now including a **weak entity** (`Contact Report`), a **multivalued attribute** (`Contact`, on Partner), and a **derived attribute** (`Time in Job`, on Employee). This is the perfect single example to learn the whole mapping process from, because it touches every case you'll need to handle.

**The conceptual model being mapped** (described in words, matching the ER diagram):
- `EMPLOYEE` (strong entity): key attribute `ID`, attribute `NAME`, derived attribute `TIME IN JOB`.
- `PARTNER` (strong entity): key attribute `ID`, attribute `NAME`, multivalued attribute `CONTACT`.
- `PRODUCT` (strong entity): key attribute `ID`, attributes `NAME`, `QUANTITY`.
- `COMPONENT` (strong entity): key attribute `ID`, attribute `NAME`, composite attribute `DESCRIPTION` (splitting into `TYPE` and `PRICE`).
- `CONTACT REPORT` (**weak entity**): attribute `NAME`, identified through its owning relationship.
- Relationships: Employee **CONTACTS** Partner (M:N, with `Contact Report` as a weak entity attached to that relationship, cardinality `0..1`); Employee **CONSULTS** Product (M:N); Product **CONTAINS** Component (1:N — "1" on Product's side, "*" on Component's side).

The mapping happens in **four clear steps** — this is the method to memorize and reuse on every design task (including your midterm and the group project).

---

## 4. Step 1 — Map the Strong Entities

**The rule:** Create a table for every strong entity. Its attributes become fields (columns). Declare the primary key.

This step is the easiest — it's almost a direct copy:

**EMPLOYEE**
| ID | NAME |
|---|---|

**PRODUCT**
| ID | NAME | QUANTITY |
|---|---|---|

**PARTNER**
| ID | NAME | CONTACT |
|---|---|---|

**COMPONENT**
| ID | NAME | DESCRIPTION |
|---|---|---|

Notice that at this stage, some of these tables are still *incomplete* on purpose — `PARTNER` still shows a plain `CONTACT` column even though it's a multivalued attribute (that gets fixed in Step 4), and `COMPONENT` still shows a single `DESCRIPTION` column even though it's composite (also fixed in Step 4). **Strong entities and their basic attributes come first — the special attribute types get handled afterward,** in their own dedicated step, to keep the process manageable.

---

## 5. Step 2 — Map the Relationships

**The rule:** Identify the type of each relationship, then apply the correct rule from Section 2:
- **M:N** → create a new table, bring in the primary keys from both entities as foreign keys.
- **1:N** → bring the primary key from the "1" side as a foreign key onto the "N" side.
- **1:1** → bring the primary key from one entity as a foreign key onto the other.

Then declare the keys on whatever you just created.

**Applying it to Rocket Manufacturing:**

`EMPLOYEE CONTACTS PARTNER` is M:N → new junction table:

**EMPLOYEE_PARTNER_CONTACT**
| EMPLOYEE_ID# | PARTNER_ID# |
|---|---|

`EMPLOYEE CONSULTS PRODUCT` is M:N → new junction table:

**EMPLOYEE_PRODUCT_CONSULTS**
| EMPLOYEE_ID# | PRODUCT_ID# |
|---|---|

`PRODUCT CONTAINS COMPONENT` is 1:N (1 Product → many Components) → the primary key from the "1" side (`Product.ID`) becomes a foreign key added directly onto the "many" side's existing table:

**COMPONENT**
| ID | NAME | DESCRIPTION | PRODUCT_ID# |
|---|---|---|---|

**Notice the difference in approach:** M:N relationships get a **brand-new table**. A 1:N relationship does **not** get a new table — it just adds one new foreign-key column to the already-existing table on the "many" side. This distinction is one of the most commonly tested ideas in this lecture — don't create an unnecessary junction table for a plain 1:N relationship.

---

## 6. Step 3 — Map the Weak Entities

**The rule:** Create a table for the weak entity. Its attributes become fields. Bring in the key of the **owner entity** (or the identifying relationship) as a foreign key. Define the **primary key** by *combining* the owner's key with the weak entity's own key — this is a **composite key**, straight from Lecture 6's vocabulary.

**Applying it to Rocket Manufacturing:** `CONTACT REPORT` is a weak entity attached to the `CONTACTS` relationship between Employee and Partner (recall from Lecture 3/5 — a weak entity's identity depends entirely on its owner).

**CONTACT_REPORT**
| NAME | EMPLOYEE_ID# | PARTNER_ID# |
|---|---|---|

Here, `EMPLOYEE_ID#` and `PARTNER_ID#` together (plus possibly `NAME`) form the composite primary key — a Contact Report doesn't have any independent identity of its own; it only exists as "the report tied to this specific employee-partner contact."

**Connecting back to Lecture 3:** remember the weak entities `Assignment` and `Lecture`, both tied with a mandatory `1..1` cardinality to `Course`? This is the exact same idea now fully implemented — the owner's key(s) get folded directly into the weak entity's own primary key.

---

## 7. Step 4 — Map the Special Attributes

**The rule (three sub-cases):**
- **Composite attribute** → just add its individual components as regular fields directly in the entity's table (no new table needed).
- **Multivalued attribute** → create a **new table**. Bring the primary key of the owner entity into this new table as a foreign key. Combine the owner's key and the multivalued attribute together to form the new table's primary key.
- **Derived attribute** → normally **not stored** at all (exactly as you learned back in Lecture 4 — it gets calculated on demand instead).

**Applying it to Rocket Manufacturing:**

`COMPONENT.DESCRIPTION` was composite (splitting into `TYPE` and `PRICE`) → update the `COMPONENT` table directly, replacing `DESCRIPTION` with its actual component fields:

**COMPONENT** *(final version)*
| ID | NAME | TYPE | PRICE | PRODUCT_ID# |
|---|---|---|---|---|

`PARTNER.CONTACT` was multivalued (a partner can have multiple contact emails) → create a brand-new table instead of trying to cram multiple values into one `PARTNER` column:

**CONTACT**
| EMAIL | PARTNER_ID# |
|---|---|

`EMPLOYEE.TIME IN JOB` was derived (calculated from a hire date, presumably) → it simply **does not appear** anywhere in the final logical model at all. Nothing to map — it gets computed at query time instead of stored.

**Job-ready angle:** This step is exactly why, in real systems, you'll sometimes see a small extra table that seems to only hold one or two columns (like this `CONTACT` table) — it's very often the result of a multivalued attribute being correctly normalized out into its own table, rather than being a design mistake.

---

## 8. The Full Final Result — All Tables Together

Putting all four steps together, here's the complete logical model for Rocket Manufacturing, shown fully populated with example data (exactly as the lecture presents it):

**EMPLOYEE**
| ID | NAME |
|---|---|
| 123 | Ronnie |
| 122 | Edson |

**PARTNER**
| ID | NAME |
|---|---|
| 001 | ABC |
| 002 | XYZ |

**PRODUCT**
| ID | NAME | QUANTITY |
|---|---|---|
| 001 | Product1 | 3 |
| 002 | Product2 | 5 |

**COMPONENT**
| ID | NAME | TYPE | PRICE | PRODUCT_ID# |
|---|---|---|---|---|
| 01 | Battery | Type1 | 15.00 | 001 |

**EMPLOYEE_PARTNER_CONTACT** *(junction table for the M:N Contacts relationship)*
| EMPLOYEE_ID# | PARTNER_ID# |
|---|---|
| 122 | 001 |

**EMPLOYEE_PRODUCT_CONSULTS** *(junction table for the M:N Consults relationship)*
| EMPLOYEE_ID# | PRODUCT_ID# |
|---|---|
| 123 | 002 |
| 123 | 001 |

**CONTACT_REPORT** *(weak entity table)*
| NAME | EMPLOYEE_ID# | PARTNER_ID# |
|---|---|---|
| Issue | 123 | 001 |

**CONTACT** *(table created from the multivalued attribute)*
| PARTNER_ID# | EMAIL |
|---|---|
| 001 | ABC |

**How to read the arrows in the original diagram (conceptually):** every foreign key column (every `#` column) is really just an arrow pointing back to the primary key of another table — `COMPONENT.PRODUCT_ID# = 001` points at `PRODUCT.ID = 001`; `EMPLOYEE_PRODUCT_CONSULTS.EMPLOYEE_ID# = 123` points at `EMPLOYEE.ID = 123`, and so on. This is Reference Integrity (Lecture 6) in action — every foreign key value you see here genuinely exists as a primary key somewhere else.

### The Same Result, in Relational Schema Notation

This is the exact same model, written the "compact" way (Section 3.2 from Lecture 6) — notice this is the format you'll most often use to *describe* a schema quickly, e.g., in a design doc or exam answer:

```
EMPLOYEE (ID, NAME)
    ID -> int
    Name -> varchar(25), names in ABC format

PARTNER (ID, NAME)
    ID -> int
    Name -> varchar(25), names in ABC format

PRODUCT (ID, NAME, QUANTITY)
    ID -> int
    Name -> varchar(50), product name in ABC format
    Quantity -> int, must be >= 0

COMPONENT (ID, NAME, TYPE, PRICE, PRODUCT_ID#)
    ID -> int
    Name -> varchar(50), component name
    Type -> varchar(255)
    Price -> decimal(10,2), must be >= 0
    Product_ID# -> int, refers to ID in the table PRODUCT

EMPLOYEE_PRODUCT_CONSULT (EMPLOYEE_ID#, PRODUCT_ID#)
    Employee_ID# -> int, refers to ID in the table EMPLOYEE
    Product_ID# -> int, refers to ID in the table PRODUCT

EMPLOYEE_PARTNER_CONTACT (EMPLOYEE_ID#, PARTNER_ID#)
    Employee_ID# -> int, refers to ID in the table EMPLOYEE
    Partner_ID# -> int, refers to ID in the table PARTNER

CONTACT_REPORT (NAME, EMPLOYEE_ID#, PARTNER_ID#)
    Name -> varchar(100), report name or title
    Employee_ID# -> int, refers to ID in the table EMPLOYEE
    Partner_ID# -> int, refers to ID in the table PARTNER

CONTACT (PARTNER_ID#, EMAIL)
    Partner_ID# -> int, refers to ID in the table PARTNER
    Email -> varchar(50), email address
```

---

## 9. One Step Further — The Physical Model

The lecture ends with a small preview of what comes *after* the logical model — actually implementing it in a real DBMS with SQL. For the `EMPLOYEE` table, the full journey across all three model levels looks like this:

| Level | Representation |
|---|---|
| **Conceptual** | `EMPLOYEE` entity with attributes `ID`, `NAME` (rectangle/ovals in an ER diagram) |
| **Logical** | `EMPLOYEE (ID, NAME)` — ID → int, is the key attribute; NAME → Varchar(255) |
| **Physical** | `CREATE TABLE EMPLOYEE (ID int, NAME varchar(255), PRIMARY KEY (ID));` |

This is a nice, compact reminder of the entire course arc so far: **Conceptual (what exists) → Logical (how it's precisely structured) → Physical (actual runnable SQL)**. You'll spend much more time in the Physical Model soon, actually writing `CREATE TABLE` statements like this yourself.

---

## 10. Quick-Reference Summary (For Exam Cramming)

- **4 general mapping principles:** Keep tables low in number, drop irrelevant optional elements, avoid unnecessary reference dependencies, and enforce integrity/restrictions throughout.
- **Relationship mapping rules (memorize exactly):**
  - **1:1** → FK on one side (or merge tables if both sides are total).
  - **1:N** → FK goes on the "many" side, referencing the "one" side's PK. No new table.
  - **M:N** → always create a new junction/associative table with FKs to both entities. Never skip this.
- **The 4-step mapping method:**
  1. **Strong entities** → one table each, attributes become fields, declare PK.
  2. **Relationships** → apply the 1:1 / 1:N / M:N rule above.
  3. **Weak entities** → own table, bring in owner's key as FK, PK = owner key + weak entity's own key (composite key).
  4. **Special attributes** → Composite = flatten into fields on the same table. Multivalued = new table with owner's PK + the attribute forming its own key. Derived = don't store it at all.
- Every `#` symbol on a column = a foreign key, referencing another table's primary key (Reference Integrity from Lecture 6, now visibly enforced).
- The full journey: **Conceptual ER diagram → Logical relational schema → Physical `CREATE TABLE` SQL.**

---

## 11. Practice Questions to Test Yourself

1. A conceptual model has `DOCTOR` and `PATIENT` connected by a `TREATS` relationship, where one doctor can treat many patients, and each patient is treated by only one doctor (1:N). How do you map this — does it need a new table? Where does the foreign key go?
2. Now suppose the requirements change: a patient can actually be treated by multiple doctors, and each doctor treats multiple patients (M:N). How does your answer to Question 1 change?
3. A weak entity `ROOM` depends on a strong entity `BUILDING` (a room only makes sense within a specific building). Walk through Step 3's rule and describe what the final `ROOM` table would need to contain.
4. `STUDENT` has a multivalued attribute `SKILLS`. Using Step 4's rule, sketch out what new table this becomes, and what its primary key would be.
5. Why does a 1:N relationship never require a brand-new table, while an M:N relationship always does? Explain the underlying reason (hint: think about how many values a single table column can hold).
6. Using the final Rocket Manufacturing schema in Section 8, if you deleted the row `PARTNER (001, ABC)`, what would go wrong in the `CONTACT`, `EMPLOYEE_PARTNER_CONTACT`, and `CONTACT_REPORT` tables? Which Lecture 6 concept explains why this is a problem?

*(Question 5 is the conceptual heart of this entire lecture — if you can explain it clearly in one or two sentences, you've genuinely understood the mapping process rather than just memorized the three bullet-point rules.)*

---

**Next step:** Send Lecture 8 whenever it's ready. Having now covered the full path from Conceptual → Logical → a first peek at Physical, the course will likely move into the Physical Model in more depth next (actual SQL `CREATE TABLE` syntax, data types, constraints) — or possibly into **normalization** (formal rules like 1NF/2NF/3NF for cleaning up a logical model, closely related to the multivalued-attribute table-splitting you just learned in Step 4). I'll tie either one directly back to this mapping method when it arrives.
