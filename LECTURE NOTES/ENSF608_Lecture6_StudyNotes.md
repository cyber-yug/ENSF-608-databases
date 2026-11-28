# ENSF 608 — Lecture 6: The Logical Model
### Full Study Notes (Beginner → Job-Ready)

This is a big turning point in the course. Lectures 3–5 kept you strictly at the **Conceptual Model** level — diagrams, no implementation detail. Lecture 6 moves you one level down to the **Logical Model**, where your ER diagram starts turning into something that actually looks like a real database: tables, rows, keys, and data types. This is the bridge between "designing on paper" and "building the real thing."

---

## 1. Where This Fits: The Three Models, Revisited

Quick recap of the hierarchy you've seen since Lecture 3:

| Model | What it is |
|---|---|
| **Conceptual Model** | Big-picture view of what the system contains, how it's organized, and what business rules apply |
| **Logical Model** ← *you are here* | Greater detail about the concepts and relationships, **including data attributes** |
| **Physical Model** | Final scheme of how data will actually be physically stored in a real database |

The key shift: a conceptual model told you *what* data exists (Student has a Name). The logical model tells you *exactly how that data is structured* — what type it is, what values are allowed, how tables connect. It's still not tied to one specific DBMS product yet (that's the Physical Model's job), but it's far more precise than a conceptual ER diagram.

**Definition:** The Logical Model was developed to **enrich a conceptual model** by explicitly defining the details associated with the data scheme. The lecture frames this around three pillars:
- **Organization** — how the data is structured into tables.
- **Domain** — what values are actually allowed in each field.
- **Integrity** — what rules keep the data correct and consistent.

We'll go through all three.

---

## 2. Four Core Vocabulary Terms: Attribute, Domain, Tuple, Schema

This is the vocabulary of relational databases — you'll use these four words constantly for the rest of the course (and your career), so get them exact.

### 2.1 Attribute
**Definition:** The **columns or fields** in a relational database table. Each attribute represents one specific piece of data or property related to an entity.

- **Example:** `name`, `age`, `salary`.
- Notice this word carries over directly from the ER diagrams you've been drawing — an "attribute" in a conceptual model becomes an actual **column** once you reach the logical model.

### 2.2 Domain
**Definition:** The **set of allowable values** for a particular attribute — defined by the type of data that attribute can hold (integers, strings, dates, etc.) and, often, additional restrictions on top of the type.

- **Example:** *Age must be an integer between 18 and 65.* Notice this isn't just "Age is an integer" — the domain also captures the *valid range*.

### 2.3 Tuple
**Definition:** A single **row or record** in a table. Each tuple contains one specific set of values — one for every attribute in the table.

- **Example:** In a table `Person`, one tuple is a single individual with actual values for Name and Email (e.g., "John Smith," "john@email.com").
- **Plain-English translation:** "Tuple" is the formal database-theory word for what you'd casually call "a row."

### 2.4 Schema
**Definition:** The **structure** of a database — how the data is organized, at the level of tables and their relationships (not the actual data values themselves).

- **Example:** An Employee database's schema might consist of tables like `Employees`, `Departments`, and `Salaries`, plus how they connect to each other.
- **Plain-English translation:** The schema is the *blueprint*; the actual rows of data are what get poured into that blueprint later.

### Worked Example (from the slides)

```
PERSON (S, NAME, STATUS, CITY)
PERSON (001, John, 10, Calgary)
PERSON (014, Lucy, 30, Recife)
```

- `PERSON (S, NAME, STATUS, CITY)` is the **schema** — it defines the structure: a table called PERSON with four attributes.
- Each line below it — `(001, John, 10, Calgary)` — is one **tuple** (one row/record).
- `S`, `NAME`, `STATUS`, and `CITY` are the **attributes** (columns).
- The specific allowed values/types for each of those columns (e.g., CITY must be a valid city name string) would be their **domain**.

**Job-ready angle:** These four words — attribute, domain, tuple, schema — are the actual technical vocabulary used in job interviews, technical documentation, and database theory textbooks. Saying "row" instead of "tuple" is fine casually, but knowing the formal term signals you understand the underlying relational model, not just SQL syntax by memorization.

---

## 3. Two Ways to Represent the Logical Model

The lecture teaches **two different notations** for writing out the same logical model — and tells you exactly when to use each one. This is a very practical, very testable section.

### 3.1 Tabular Representation
Exactly what it sounds like: draw the actual table(s), with column headers and rows of example data.

**Example:**

**STUDENT**
| ID | NAME |
|---|---|
| 001 | Alex |
| 002 | Sarah |

**ACTIVITY**
| STUDENT_ID# | DESCRIPTION | COST |
|---|---|---|
| 001 | Photography | $15 |
| 002 | Painting | $20 |

**Use this when:**
- Seeing several tuples together at once.
- Reading and comparing actual data.
- Showing the current **relation instance** (the actual data sitting in the table right now, as opposed to just its structure).
- Understanding what a query would return.

### 3.2 Relational Schema Notation
A compact, text-based way of describing a table's structure, its attributes, and the constraints/domains on each attribute — without needing to draw out any actual rows.

**Example:**
```
STUDENT (ID, NAME)
    ID -> int
    Name -> Varchar(25), in ABC format

ACTIVITY (STUDENT_ID#, DESCRIPTION, COST)
    STUDENT_ID -> int, must be in the system
    Description -> Varchar(25), in ABC format
    Cost -> Double, must be > 0
```

**How to read this notation:** `TableName (Attribute1, Attribute2, ...)` — the attributes in parentheses are the table's columns. The `#` symbol after an attribute (like `STUDENT_ID#`) is a common way of flagging that attribute as a **foreign key** (more on this in Section 4). Below the table name, each attribute gets its data type and any extra constraints spelled out.

**Use this when:**
- Describing a relation (table) concisely, without needing example data.
- Discussing attributes, keys, domains, and constraints.
- Writing examples in database theory.
- Reasoning about individual tuples abstractly, rather than looking at specific ones.

### Populating a Schema
The lecture shows how a relational schema gets "populated" with actual tuples — this is just the schema notation and the tabular notation representing the *same* underlying data, side by side:

```
STUDENT (001, Alex)
STUDENT (002, Sarah)
STUDENT (003, Daniel)
STUDENT (004, Maria)

ACTIVITY (001, Swimming, 25.00)
ACTIVITY (001, Photography, 15.00)
ACTIVITY (002, Yoga, 10.00)
ACTIVITY (004, Painting, 20.00)
```

Notice something important here: **Student 003 (Daniel) has no matching row in ACTIVITY.** This is completely valid — it just means Daniel hasn't signed up for any activity yet. Also notice Student 001 (Alex) appears **twice** in ACTIVITY (once for Swimming, once for Photography) — one student can have multiple activities. This is exactly the one-to-many relationship pattern from Lecture 4, now shown as actual populated tables instead of an ER diagram.

**Job-ready angle:** Being able to fluently translate between these two notations — a drawn table and the compact `TableName(attr1, attr2, ...)` schema notation — is something you'll do constantly, whether reading documentation, writing a design doc, or sketching a schema on a whiteboard in an interview.

---

## 4. Types of Keys in the Logical Model

You've already met "key attributes" conceptually back in Lecture 4. Now you get the specific vocabulary for different *kinds* of keys — this is one of the most heavily-tested topics in any databases course, so know all four cold.

### 4.1 Primary Key (PK)
**Definition:** The attribute (or set of attributes) chosen to **uniquely identify** each row in a table.

**Example:**
```
PERSON (ID, NAME, ADDRESS)
```
Here, `ID` is the Primary Key — every person in the table has a unique ID, and it's the one official attribute the table uses to distinguish rows from each other.

### 4.2 Candidate Key
**Definition:** An attribute (or combination of attributes) that **could** serve as the primary key — it satisfies uniqueness — but wasn't the one actually chosen.

**Example:**
```
COURSE (COD, ID, NAME, SCHEDULE)
```
If both `COD` (course code) and `ID` could each independently and uniquely identify a course, both are **candidate keys**. You'd pick one of them to be the actual Primary Key, and the other remains a candidate key — still unique, just not the "official" one chosen for the job.

**Connecting back to Lecture 4:** remember "multiple candidate keys" from the Key Attribute technical points? This is exactly that idea, now given its own formal name.

### 4.3 Foreign Key (FK)
**Definition:** An attribute in one table that refers to the **primary key of another table**, creating a link between the two.

**Example:**
```
COMPONENT (ID, NAME, DESCRIPTION, PARTNER_ID#, PRODUCT_ID#)
```
Here, `PARTNER_ID#` and `PRODUCT_ID#` are Foreign Keys — they're not unique identifiers of a Component itself; instead, each one points back to a row in the `PARTNER` table and the `PRODUCT` table respectively. This is exactly the mechanism that implements the **relationships** you drew as diamonds back in Lectures 3–5 — a relationship in an ER diagram becomes a foreign key column once you reach the logical model.

**Reminder from Lecture 4:** at the *conceptual* level, you were told to avoid modeling a relationship as an attribute (e.g., don't put `Partner ID` inside `Component` as a conceptual attribute — model `SUPPLIES` as a proper relationship diamond instead). Now you can see *why* that rule made sense: it kept the conceptual model clean. But once you reach the **logical model**, that relationship *has* to become a real foreign key attribute — this is the expected, correct transformation at this stage.

### 4.4 Composite Key
**Definition:** A primary key that is made up of **more than one attribute together** — no single attribute is unique on its own, but the *combination* of two or more attributes is unique.

**Example (from the slides' summary table):**
```
reviewer_name + published_date
```
Neither `reviewer_name` alone (many reviews could share a reviewer) nor `published_date` alone (many reviews could be posted the same day) is unique by itself — but together, the *combination* uniquely identifies a row (assuming the same reviewer doesn't publish two reviews on the exact same date).

### 4.5 Real Worked Example — All Four Key Types Together

The slides give a great "put it all together" example using a library system with four tables: `users`, `checkouts`, `books`, `reviews`, and `addresses`.

| Key type | Where it shows up |
|---|---|
| **Primary Key (PK)** | `users.id`, `checkouts.id`, `books.id`, `reviews.id` — each table has its own unique row identifier |
| **Foreign Key (FK)** | `user_id` in the `addresses` table (points back to `users.id`); `user_id` and `book_id` in `checkouts` (point back to `users.id` and `books.id`); `book_id` in `reviews` (points back to `books.id`) |
| **Candidate Key** | `books.isbn` — an ISBN is also a naturally unique way to identify a book, but `books.id` was chosen as the actual Primary Key instead |
| **Composite Key** | `reviewer_name + published_date` — together, unique enough to identify a specific review in some designs |

**Reading this like a real system:** the `checkouts` table is a great real-world example of exactly what Lecture 5's practice questions were hinting at — it's a table whose *entire purpose* is to connect two other tables (`users` and `books`) together, carrying its own extra data (`checkout_date`, `return_date`). This is precisely the "relationship with its own attributes" idea from Lecture 4, now implemented as a real table with two foreign keys.

**Job-ready angle:** This exact four-table pattern (a couple of "main" entity tables, plus a linking table with foreign keys to both) is *the* most common structure you'll see in real production databases — e-commerce (`orders` linking `customers` and `products`), social media (`likes` linking `users` and `posts`), and so on. Recognizing PK/FK/candidate/composite keys on sight is a core, constantly-used skill.

---

## 5. Domain: Data and Semantics

You already met "Domain" as one of the four core vocabulary terms (Section 2.2) — this section goes one level deeper and splits domain into two parts.

**Definition (expanded):** A domain has two components:
- **Data (the type)** — the technical data type the attribute holds.
- **Semantics (the meaning)** — what that data actually *represents* in the real world, beyond just its type.

**Worked example from the slides:**

| | Value |
|---|---|
| **Attribute** | City |
| **Data Type** | Varchar(20) |
| **Semantics** | Name of Cities in Canada |

**Why this distinction matters:** knowing that `City` is a `Varchar(20)` tells you *how* it's stored — but it tells you nothing about whether "Tokyo" or "1234" would be a *valid* value for this particular field. The semantics — "Name of Cities in Canada" — is what actually defines the *real* set of allowed values. Two attributes can have the exact same data type (`Varchar(20)`) but completely different valid semantics (a `City` field vs. a `Last Name` field are both `Varchar` strings, but obviously mean very different things and would fail validation against each other's real-world meaning).

**Job-ready angle:** This is why "just use a string" is never a complete answer in real database design — a good schema captures not just the type, but the *meaning* and constraints behind that type (through domain rules, validation logic, or even a dedicated lookup table of valid Canadian cities).

---

## 6. Integrity Restrictions

**Definition:** Rules that protect the correctness and consistency of the data in the database. The lecture identifies **four types**, each with a concrete example:

| # | Type | Definition | Example |
|---|---|---|---|
| 1 | **Business** | A rule that comes from the actual business requirements/policies of the system | *A student can only enroll in 3 courses.* |
| 2 | **Null** | A rule about whether an attribute is allowed to have no value | *Insurance number cannot be empty.* |
| 3 | **Domain** | A rule that restricts values to the correct type/range for that attribute | *Payment is an integer.* |
| 4 | **Reference** | A rule ensuring a foreign key value actually exists in the table it refers to (this is also known more formally as **referential integrity**) | *The business partner needs to be in the system* (i.e., you can't record a Component as supplied by a Partner ID that doesn't actually exist in the Partner table). |

**How these connect to everything else in this lecture:**
- **Business integrity** rules are exactly the kind of thing you'd capture as a specific cardinality back in Lecture 4 (e.g., "0 to 3 courses" for Student ENROLLS IN Course) — they come directly from real requirements, never assumptions.
- **Null integrity** connects to the "Non-null" technical point about key attributes from Lecture 4 — a Primary Key must never be null, and other attributes may or may not be allowed to be null depending on business rules.
- **Domain integrity** connects straight back to Section 5 above — this is the rule layer that actually *enforces* a domain (Payment must be an integer > 0, City must be a real Canadian city, etc.).
- **Reference integrity** is what makes Foreign Keys actually meaningful — without it, you could have a `Component` pointing to a `Partner ID` that doesn't exist anywhere, which would be a broken, inconsistent database.

**Real-world example to make Reference integrity click:** Imagine an online store where an `Order` has a `Customer ID` foreign key. Reference integrity is exactly what prevents an order from existing with a `Customer ID` pointing to a customer account that was deleted — most real databases will either block the deletion, or require you to explicitly say what should happen to related orders first (this cascading behavior is something you'll likely see formalized when you get to SQL and constraint syntax later in the course).

**Job-ready angle:** These four integrity types are the actual vocabulary DBAs and backend engineers use when discussing data quality bugs. If an interviewer asks "how would you prevent bad data here?", answering in terms of these four categories (Business/Null/Domain/Reference) is exactly the structured, precise answer they're looking for.

---

## 7. Quick-Reference Summary (For Exam Cramming)

- **Logical Model** = enriches the conceptual model with real structural detail: Organization, Domain, Integrity.
- **4 core terms:** Attribute (column), Domain (allowed values), Tuple (row), Schema (table structure blueprint).
- **2 ways to represent a logical model:** Tabular (draw the actual table + example rows — good for seeing real data) vs. Relational Schema notation (`Table(attr1, attr2, ...)` with types/constraints listed below — good for concise theoretical description).
- **4 key types:**
  - **Primary Key (PK)** — the chosen unique identifier for a row.
  - **Candidate Key** — an attribute that *could* have been the PK but wasn't chosen.
  - **Foreign Key (FK)** — an attribute pointing to another table's Primary Key; this is how ER-diagram relationships get implemented at the logical level.
  - **Composite Key** — a key made of multiple attributes combined, where no single one is unique alone.
- **Domain = Data type + Semantics** (what it's stored as, vs. what it actually means/represents).
- **4 types of Integrity restrictions:** Business (real-world policy rules), Null (can this be empty?), Domain (type/range correctness), Reference (foreign keys must point to something real — referential integrity).

---

## 8. Practice Questions to Test Yourself

1. In `EMPLOYEE (EmpID, Name, DeptID#)`, identify: which is the Primary Key, and which is the Foreign Key? What table does the Foreign Key most likely point to?
2. A `Flight` table has both `FlightNumber` and a combination of `Airline + DepartureTime + Origin` that could each uniquely identify a flight. If `FlightNumber` is chosen as the Primary Key, what do you call the other option?
3. Write a relational schema (using the notation from Section 3.2) for a `BOOK` table with an ID, Title, and Price, where Price must be a positive number.
4. A system enforces "A customer's email address cannot be empty." Which of the four integrity types is this, and why?
5. Explain, in your own words, why a Foreign Key at the logical/relational level is not a violation of the "don't store relationships as attributes" rule you learned for the *conceptual* model in Lecture 4. What changed between the two model levels?
6. Using the library example from Section 4.5, what specific real-world problem would occur if Reference integrity were *not* enforced on `checkouts.book_id`?

*(Question 5 is the single most important conceptual bridge in this entire lecture — if you can explain that clearly, you understand the actual relationship between the Conceptual and Logical models, not just the individual vocabulary terms.)*

---

**Next step:** Send Lecture 7 whenever it's ready. Having now covered Conceptual Model I–III and the Logical Model, the most likely next step is either a deeper dive into the **Physical Model** (actual DBMS implementation, `CREATE TABLE` syntax) or a dedicated lecture on **normalization** (a formal process for cleaning up a logical model to avoid data redundancy and anomalies) — both build directly on the keys and integrity concepts from this lecture, so I'll tie it back here when it arrives.
