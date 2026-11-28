# ENSF 608 — Lecture 4: Conceptual Model II
### Full Study Notes (Beginner → Job-Ready)

Lecture 3 gave you the three basic ER building blocks (entity, attribute, relationship) and the design method. Lecture 4 zooms into two of those pieces in much more technical detail: **the different types of attributes**, and **how to precisely define relationships using cardinality**. This is the lecture where ER diagrams stop being "rough sketches" and start being precise enough to actually build a database from.

---

## 1. Quick Recap: Where This Fits

Slide 2 repeats the three-model hierarchy from Lecture 3 as a reminder — you're still working at the **Conceptual Model** level:

- Independent of the DBMS.
- High-level abstraction.
- **Informs:** what data/structures might exist.
- **Does NOT inform:** how to store it or how to manipulate it.

Keep this in mind through the whole lecture — even though we're about to get much more precise (exact cardinalities, attribute types), we are *still* not talking about actual database tables yet. That comes later (Logical/Physical models).

---

## 2. Attribute Types — The Real Core of This Lecture

Lecture 3 told you attributes are drawn as ovals/circles and describe a property of an entity. Lecture 4 breaks attributes into **four distinct types**, each with its own notation. This is very testable — know all four cold.

### 2.1 Key Attribute
**Definition:** An attribute that **uniquely identifies** each instance of an entity — no two instances can share the same value.

**Notation:** A circle with the attribute name **underlined** (e.g., `ID`, `Code`).

**Example:**
```
Student ID: 30124567
Name: John Smith
Address: Calgary
```
Here, `Student ID` is the key attribute — it's the one guaranteed to be different for every student.

**Technical points to memorize (these read almost like exam bullet points):**
- **Uniqueness** — every entity instance must have a different key value.
- **Non-null** — a key must have a value for *every* instance; you can't have a student with no ID.
- **Stability** — prefer keys whose values are unlikely to change over time (a Student ID is stable; a phone number is not — don't use a phone number as a key).
- **Multiple candidate keys** — an entity can have more than one attribute that *could* uniquely identify it (e.g., a student might have both a Student ID and a unique university email — both are "candidate keys," but you'd typically pick one as the actual primary key later).

**Real-world example:** A Canadian Social Insurance Number (SIN) or a driver's license number — both uniquely identify a person, but you'd pick one as your actual system key.

**Job-ready angle:** Choosing the *wrong* key attribute (like using an email address that a user might change) is one of the most common real-world database design mistakes — it causes major headaches when that "unique, stable" assumption turns out to be false. This is why the "Stability" point exists.

### 2.2 Composite Attribute
**Definition:** An attribute that can be **broken down into smaller, meaningful sub-parts**.

**Notation:** A circle for the main attribute, with lines branching to smaller circles for each component.

**Example:** `NAME` splits into `FIRST NAME` and `LAST NAME`. Each sub-part is meaningful on its own (you could search "give me everyone with last name Smith").

**Other real-world examples:** `Address` → Street, City, Province, Postal Code. `Full Name` → First, Middle, Last.

**Job-ready angle:** This decision (store as one field or split into components) is one of the first real design choices you make in any signup form or customer database — split it if you'll ever need to search/sort/filter by the individual pieces (e.g., "show me all customers in Calgary" requires City to be its own field).

### 2.3 Multivalued Attribute
**Definition:** An attribute that can hold **more than one value** for a single entity instance.

**Notation:** A **double circle** (two concentric circles) around the attribute name.

**Example:**
```
Student ID: 30124567
Name: Emily Carter
Phone Number: 403 555 1234, 587 555 5678
```
Emily has *two* phone numbers stored under the same attribute.

**Technical points:**
- **Multiple values** — one entity instance can have zero, one, or several values for this attribute.
- **Different from composite** — this is a common mix-up, so memorize the distinction: a **composite** attribute splits into different *types* of sub-values (First Name ≠ Last Name — they mean different things). A **multivalued** attribute holds *several values of the same type* (Phone Number 1 and Phone Number 2 are both just... phone numbers).
- **Separate table on conversion** — when you eventually convert this conceptual model into an actual relational database (a future lecture), a multivalued attribute typically becomes its **own separate table** linked back to the original entity, because a standard relational table cell can only hold one value.

**Real-world example:** A person can have multiple email addresses, multiple skills on a resume, or multiple phone numbers — all classic multivalued attributes.

### 2.4 Derived Attribute
**Definition:** An attribute whose value can be **calculated** from other stored attributes rather than stored directly.

**Notation:** A **dashed circle** around the attribute name.

**Example:**
```
Student ID: 30124567
Name: Alex Morgan
Date of Birth: March 15, 2001
Age: calculated
```
`Age` isn't stored directly — it's calculated from `Date of Birth` whenever it's needed.

**Technical points:**
- **Calculated value** — obtained from other available data, not entered directly.
- **May not be stored** — derived values often don't need to be physically stored in the database at all.
- **Avoid inconsistency** — this is the *real reason* derived attributes exist as a concept: if you stored `Age` directly, it would become wrong the day after someone's birthday unless you remembered to update it everywhere. Calculating it on demand means it's *always* correct.
- **Can involve multiple attributes** — e.g., `Total Price` can be derived from `Quantity × Unit Price`.
- **Different from composite** — composite splits into parts; derived is calculated from other data.

**Real-world example:** An e-commerce order's `Total` (derived from line items), or a "years as a customer" field derived from a signup date. This exact pattern — "don't store what you can calculate" — is a core database design principle you'll reuse for your entire career, because storing derived data that goes stale is one of the most common sources of real bugs in production systems (e.g., a cached "total followers" count on a social media profile that becomes wrong).

### Attribute Types — Quick Comparison Table

| Type | Notation | Core idea | Example |
|---|---|---|---|
| Key | Underlined circle | Uniquely identifies the entity instance | Student ID |
| Composite | Circle branching into sub-circles | Splits into meaningful sub-parts | Name → First + Last |
| Multivalued | Double circle | Can hold multiple values of the same type | Phone Numbers |
| Derived | Dashed circle | Calculated from other stored attributes | Age (from Date of Birth) |

---

## 3. Relationships — Going Deeper

Lecture 3 introduced relationships as diamonds connecting entities. Lecture 4 teaches you how to describe them **precisely** using **cardinality**.

**Definition (recap):** A relationship describes an association between two or more entities and represents a business rule of the system.

### 3.1 Cardinality — The Big New Concept

**Cardinality** specifies exactly *how many* instances of one entity can be associated with one instance of another entity in a relationship. It's written as a range next to each entity: `1..1`, `0..1`, `1..N`, `0..N`, or even an exact number like `3..3`.

**How to read the notation:** The numbers next to an entity describe how many *of that entity* can be linked to **one instance of the entity on the other side**. This trips people up at first, so slow down and read the examples below carefully.

### 3.2 The Four Core Patterns (memorize these with their real examples)

**① One-to-One (exactly one on both sides)**
```
[Person] --1..1--<HAS>--1..1-- [Passport]
```
- A person has exactly one passport.
- A passport belongs to exactly one person.
- **Real-world example:** A Canadian citizen and their SIN record; a car and its VIN registration.

**② One-to-Many (mandatory on one side)**
```
[Department] --0..N--<HAS>--1..1-- [Employee]
```
- A department has zero or many employees.
- Each employee belongs to *exactly one* department.
- **Real-world example:** One company department can contain many employees, but each employee reports to only one department at a time.

**③ Many-to-Many (optional on both sides)**
```
[Student] --0..N--<TAKES>--0..N-- [Course]
```
- A student can take zero or many courses.
- A course can have zero or many students.
- **Real-world example:** Students and courses, actors and movies, authors and books (you already saw this exact pattern in the Library example from Lecture 3!).

**④ Exact Number Constraint**
```
[Team] --3..3--<HAS>--1..1-- [Member]
```
- A team has *exactly* 3 members (not "zero or many," not "up to N" — a hard business rule).
- Each member belongs to exactly one team.
- **Real-world example:** A sports team requiring exactly 3 players for a specific event roster, or a company policy requiring exactly 2 approvers on every purchase order.

**The one thing to internalize:** cardinality isn't a technical/mathematical afterthought — it comes directly from **real business rules**. "A department has 0 to N employees" isn't something you guess; it's something you'd confirm by asking the client "can a department exist with zero employees? Is there a maximum?"

### 3.3 The Worked Example From the Slides

The lecture gives five concrete relationships with cardinalities — this table is very likely to show up in some form on an exam, so know how to read every line of it:

| Relationship | Reading (cardinality in plain English) |
|---|---|
| Student **ENROLLS IN** Course | A Student enrolls in 0 to 5 Courses. A Course has 0 to 30 Students enrolled. |
| Professor **TEACHES** Course | A Professor teaches 0 to 3 Courses. A Course is taught by 0 to N Professors. |
| Course **HOLDS** Lecture | A Course holds 1 to N Lectures. Each Lecture is held in exactly 1 Course. |
| Course **ASSIGNS** Assignment | A Course assigns 3 to N Assignments. Each Assignment is assigned in exactly 1 Course. |
| Professor **CONDUCTS** Lecture | A Professor conducts 0 to N Lectures. A Lecture is conducted by 0 to N Professors. |

Notice how these connect straight back to the **weak entities** from Lecture 3: `Lecture` and `Assignment` are weak entities, and here you can see *why* precisely — "Each Lecture is held in exactly 1 Course" and "Each Assignment is assigned in exactly 1 Course" — both have a mandatory `1..1` dependency on Course, which is exactly what makes them weak (their identity/existence depends entirely on their parent Course).

Also notice the real business-rule detail: "Course ASSIGNS Assignment: 3 to N" — this isn't a generic "0 to many," it's a specific rule (every course must have *at least 3* assignments). This is exactly the kind of precise constraint you'd only learn by asking the professor/client directly — never assume it.

### 3.4 Best Practices for Writing Relationships (Slide 11 — very practical, very testable)

1. **Use verbs for relationship names.** A relationship name should describe an action or association — `ENROLLS IN`, `TEACHES`, `SUPPLIES` — not a noun.
2. **Always define cardinality.** Every relationship needs its range specified: `1..1`, `0..1`, `1..N`, `0..N`, or an exact number.
3. **Read both directions.** A well-formed relationship makes sense read from either entity's perspective: "A Professor TEACHES Courses" **and** "A Course IS TAUGHT BY Professors." If it only makes sense one way, revisit your design.
4. **Base cardinality on business rules, not assumptions.** Don't guess "probably one-to-many" — confirm it against the actual requirements of the system. (This is exactly why the Course-Assignment example specifies "3 to N" instead of a generic range — that number came from an actual business rule.)
5. **Avoid storing relationships as attributes.** This is a subtle but important conceptual-model rule: if a Partner supplies a Component, model `SUPPLIES` as a proper **relationship** (diamond) — don't just quietly add `Partner ID` as an attribute inside the `Component` entity. Attributes describe properties of *one* entity; relationships describe connections *between* entities, and conflating the two breaks the clarity of your conceptual model (this distinction disappears later when you convert to a relational schema and foreign keys *do* become attributes — but at the conceptual level, keep them separate).
6. **Relationships can have their own attributes.** Sometimes a piece of information belongs to the *relationship itself*, not to either entity individually. Example: `Student ENROLLS IN Course` could have an `Enrollment Date` or `Grade` attached — that data doesn't belong to "Student" alone or "Course" alone, it only exists at the *intersection* of a specific student and a specific course.

**Job-ready angle:** Rule #6 (relationship attributes) is one of the most commonly-missed details by students first learning ER modeling, and it directly foreshadows something you'll build formally later: in a real relational database, a many-to-many relationship with its own attributes becomes what's called a **junction/associative table** (e.g., an `Enrollment` table with `StudentID`, `CourseID`, `Grade`, `EnrollmentDate`). Recognizing this pattern now will make that later lecture click immediately.

---

## 4. Quick-Reference Summary (For Exam Cramming)

**Attribute types (know the notation for each):**
- **Key** → underlined circle → uniquely identifies each instance (unique, non-null, stable, may have multiple candidates)
- **Composite** → circle branching into sub-circles → splits into meaningful parts (Name → First + Last)
- **Multivalued** → double circle → multiple values of the *same type* (multiple phone numbers) → becomes its own table later
- **Derived** → dashed circle → calculated from other data (Age from DOB) → avoids inconsistency, often not stored

**Relationships & cardinality:**
- Cardinality = how many instances of one entity connect to one instance of another; written as ranges (`0..1`, `1..1`, `0..N`, `1..N`, or exact numbers like `3..3`).
- 4 core patterns: **One-to-One**, **One-to-Many**, **Many-to-Many**, **Exact Number Constraint**.
- Relationship names = verbs. Always specify cardinality. Read both directions. Base numbers on real business rules, not guesses.
- Don't hide a relationship as a foreign-key-style attribute at the conceptual level — model it as a proper relationship.
- Relationships can carry their own attributes when the data belongs to the *connection itself* (e.g., Grade on an Enrollment).

---

## 5. Practice Questions to Test Yourself

1. A `Book` entity has an `ISBN`. Why is ISBN a **key** attribute rather than just a regular attribute? What would break if it weren't unique or weren't stable?
2. Is a `Full Address` field that splits into Street/City/Postal Code a composite or multivalued attribute? What about a "Languages Spoken" field where someone can list several languages?
3. Give one example (not from the notes) of a derived attribute, and explain what stored attributes it would be calculated from.
4. Write the cardinality for this business rule yourself: "Each Customer can place zero or many Orders. Each Order belongs to exactly one Customer." What pattern is this (one-to-one / one-to-many / many-to-many)?
5. A `Doctor` **TREATS** a `Patient`, and this relationship needs to record the `Diagnosis Date` and `Treatment Notes`. Where should those two pieces of data live — on Doctor, on Patient, or somewhere else? Why?
6. Why does the lecture say "avoid storing relationships as attributes" at the conceptual level, even though this is exactly what a foreign key will do later in the physical/logical model?

*(Question 5 is the one students get wrong most often — if you're unsure, re-read Section 3.4, rule #6, before checking your own answer.)*

---

**Next step:** Send Lecture 5 whenever you're ready. Given the pattern so far (Intro → Conceptual Model I → Conceptual Model II), expect the course to move next toward converting these conceptual ER diagrams into an actual **Logical Model** (likely relational schemas, keys becoming real primary/foreign keys, and multivalued/many-to-many relationships turning into actual tables) — I'll tie it directly back to the attribute types and cardinalities from this lecture when it arrives.
