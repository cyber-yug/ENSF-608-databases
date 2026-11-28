# ENSF 608 — Lecture 2: Introduction to Databases
### Full Study Notes (Beginner → Job-Ready)

This guide walks through every concept from Lecture 2, in plain language, with real examples and notes on why it actually matters on the job. Read it top to bottom the first time — after that, use it as a reference.

---

## 1. What is "Data"?

**Definition:** Data is raw, unprocessed facts. On its own, a single piece of data doesn't mean much — it only becomes useful (turns into *information*) once it's organized, processed, or analyzed.

Think of it this way:
- `72` — this is just data. Meaningless by itself.
- "Patient heart rate is 72 bpm, measured at 9:00 AM" — this is **information**. Same number, but now it has context and purpose.

Data comes in **three types**, and this classification is one of the most important things to memorize because it determines *how* you'll store it.

### Structured Data
Data that fits neatly into rows and columns — a rigid, predictable format. Think spreadsheets or database tables.

- **Examples:** A table of employees (ID, Name, Salary, Department); bank transaction records; a list of product SKUs and prices.
- **Where you store it:** Relational databases (MySQL, PostgreSQL, SQL Server).
- **Job-ready angle:** Almost every backend system that handles money, inventory, or user accounts (e-commerce checkout, payroll systems, hospital patient records) relies on structured data because it needs consistency and accuracy.

### Unstructured Data
Data with no predefined format or organization — it doesn't fit into a table at all.

- **Examples:** Emails, Word documents, images, videos, audio recordings, social media posts.
- **Where you store it:** File systems, object storage (like Amazon S3), or NoSQL databases designed for blobs of content.
- **Job-ready angle:** If you've ever worked with an app that stores user-uploaded photos (Instagram, LinkedIn profile pictures) — that's unstructured data being handled behind the scenes.

### Semi-Structured Data
Data that doesn't live in a strict table, but still has *some* organizational structure (tags, labels, hierarchy) that makes it easier to parse than fully unstructured data.

- **Examples:** JSON files, XML documents, emails (structured metadata like sender/subject + unstructured body text).
- **Where you store it:** NoSQL databases (like MongoDB) are built specifically for this.
- **Job-ready angle:** Nearly every modern web API (REST APIs) sends and receives data as JSON — this is semi-structured data. If you become a web developer, you'll work with this constantly.

**Quick self-check:** Is a spreadsheet of student grades structured, semi-structured, or unstructured? → *Structured* (fixed columns: Name, Course, Grade).

---

## 2. Why Data Storage Is Important

The lecture highlights that **different types of data need different storage strategies** — you can't use a one-size-fits-all approach. Three key factors decide *how* you store data:

| Factor | What it means | Real-world example |
|---|---|---|
| **Complexity** | How intricate the relationships between data points are | A university database with students, courses, professors, and enrollments all linked together is far more complex than a simple to-do list |
| **Scalability** | Can the storage system grow as data volume increases? | Netflix needs a database that can scale to handle millions of users streaming simultaneously — a small local database wouldn't survive that load |
| **Flexibility** | Can the structure adapt when requirements change? | An e-commerce catalog where each product category has different attributes (a shirt has "size/color", a laptop has "RAM/CPU") needs a flexible schema |

**Job-ready angle:** In an interview, if asked "why not just store everything in Excel?", your answer should reference these three factors — Excel fails at scalability and complexity almost immediately once an app has real users.

---

## 3. What Can Go Wrong With Data Storage?

Four failure points the lecture calls out — these map directly onto real responsibilities of a database administrator (DBA) or backend engineer:

1. **Validation** — Bad or incorrect data gets stored because there's no check on what's allowed in.
   - *Example:* A signup form that lets someone enter "abc" as their age, or store a negative price for a product.
   - *Fix:* Constraints (e.g., `CHECK (age > 0)`), data types, input validation at the application layer.

2. **Security** — Unauthorized access to sensitive data.
   - *Example:* A poorly secured database gets breached and customer credit card numbers leak (this happens to real companies — Equifax, Target, etc.).
   - *Fix:* Access control, encryption, authentication.

3. **Recovery** — What happens if data is lost (hardware failure, accidental deletion, ransomware)?
   - *Example:* A hospital's server crashes and there's no backup — years of patient records gone.
   - *Fix:* Regular backups, replication, disaster recovery plans.

4. **Performance** — The system becomes too slow as data grows.
   - *Example:* A query that takes 10 seconds to return search results because a table with millions of rows has no index.
   - *Fix:* Indexing, query optimization, proper database design (this is literally what most of this course will teach you).

**Job-ready angle:** These four categories are basically the job description of a Database Administrator / backend engineer. If you can talk fluently about validation, security, recovery, and performance in an interview, you sound like someone who's actually worked with production systems.

---

## 4. What Is a Database?

**Definition:** A database is a system used to **store, maintain, and access** data — organized in a way that makes it easy to retrieve and use later.

Three core functions:
- **Store** — hold the data somewhere persistent (it survives after you turn the computer off).
- **Querying** — let users/programs ask questions of the data ("show me all students enrolled in ENSF 608").
- **Handling** — manage updates, deletions, concurrent access (multiple people using it at once), etc.

**Analogy:** Think of a database like a well-organized filing cabinet with a librarian (the DBMS, covered below) who knows exactly where everything is, can find it instantly, and won't let two people accidentally overwrite the same folder at the same time.

---

## 5. Types of Databases

There are three major categories covered: **Hierarchical**, **Relational**, and **NoSQL**.

### 5.1 Hierarchical Database
Organizes data like a **tree**: one root, branching into parent-child relationships. Each child has exactly **one** parent, but a parent can have **many** children.

- **Real example:** Your computer's file system — `C:\Users\John\Documents\Resume.docx`. "Documents" is a child of "John", which is a child of "Users", which is a child of "C:". Each folder has one parent folder.
- **Another example:** An organizational chart — a CEO has multiple VPs reporting to them, each VP has managers reporting to them, and so on.
- **Best for:** Data that is naturally tree-shaped (file systems, org charts).
- **Limitation:** Struggles when data doesn't fit neatly into a single-parent structure (e.g., "many-to-many" relationships, like a student taking many courses and each course having many students).

### 5.2 Relational Database
Stores data in **tables** (called "relations"), made of **rows** (records) and **columns** (attributes/fields). Tables are linked to each other using **keys** — this is the "relational" part.

- **Primary Key:** A unique identifier for each row in a table (e.g., `studentID`).
- **Foreign Key:** A field in one table that refers to the primary key in another table, creating a link between the two.

**Example table (from the lecture):**

| studentID | name | program |
|---|---|---|
| 101 | Ana | Software Engineering |
| 102 | John | Electrical Engineering |

Now imagine a second table, `Enrollments`, with a `studentID` column that links back to this table — that's a foreign key creating a relationship between "students" and "the courses they've taken."

- **Real-world uses:** Banking systems (account balances must always be accurate — no room for inconsistency), inventory management (Amazon's warehouse stock tracking), academic records (your university's transcript system).
- **Popular software:** MySQL, PostgreSQL, Oracle DB, Microsoft SQL Server.
- **Why it matters for this course:** ENSF 608 will spend a large chunk of time on relational databases specifically — this is the foundation for SQL, which you'll be writing constantly in industry jobs.

### 5.3 NoSQL Database
Built to handle **large-scale**, **unstructured**, or **semi-structured** data — and to scale easily across many machines (distributed systems).

NoSQL databases come in a few storage "flavors":
- **Document-based** (e.g., MongoDB) — stores data as JSON-like documents.
- **Key-value** (e.g., Redis) — simple pairs, like a giant dictionary (`"username123": "John Smith"`).
- **Column-based** (e.g., Cassandra) — optimized for reading/writing large columns of data quickly.
- **Graph-based** (e.g., Neo4j) — optimized for representing *relationships* between data points (perfect for social networks).

- **Real-world uses:** Real-time web apps (chat apps), big data analytics, social networks (Facebook's friend graph), content management systems.
- **Why it matters:** NoSQL trades some of the strict consistency of relational databases for flexibility and massive scalability — a trade-off you'll need to understand to pick the right tool for a job.

---

## 6. Comparing the Three: When Do You Use Which?

The lecture gives four real scenarios and asks you to match them to the right database type — this is exactly the kind of question you'll see on an exam **and** in a system-design interview.

| Scenario | Best Fit | Why |
|---|---|---|
| University registration system | **Relational** | Highly structured data with clear relationships (students ↔ courses ↔ grades) that need consistency |
| File directory | **Hierarchical** | Naturally follows a tree structure (folders within folders) |
| Social network connections | **NoSQL (Graph)** | Relationships between users (follows, friends, likes) are the *central* thing being modeled — graph databases are built exactly for this |
| Online product catalogue with varying attributes | **NoSQL (Document)** | Different products have different attributes (a book has "author," a phone has "screen size") — a rigid table structure would waste space or require constant schema changes |

**How to think about this on an exam or in an interview:** Ask yourself — *"Does this data have a fixed, predictable structure that rarely changes, and do I need strong consistency (e.g., money)?"* → Relational. *"Is the structure naturally tree-shaped?"* → Hierarchical. *"Do I need massive scale, flexible/changing structure, or is the relationship between items the main point?"* → NoSQL.

---

## 7. Database Management System (DBMS)

**Definition:** A DBMS is the **software** that sits between users/applications and the actual database. It handles storage, retrieval, updates, and security — you almost never touch the raw data files directly; you go through the DBMS.

**Examples:** MySQL, PostgreSQL, Oracle DB, Microsoft SQL Server.

### Database vs. DBMS — Don't Confuse These (Common Exam Trap)

| Database | DBMS |
|---|---|
| An organized *collection* of data | The *software* used to manage that data |
| Contains tables, records, relationships | Creates, queries, updates, and protects the data |
| Example: a university course database (the actual data) | Example: MySQL, PostgreSQL, SQL Server (the tool that runs and manages that data) |

**Analogy:** The database is the *book* — the actual content. The DBMS is the *library system* — the software/process that lets you check books in and out, search the catalog, and make sure nobody steals a book. You (the user) almost never manage the shelves directly; you go through the librarian (DBMS).

**Job-ready angle:** When a job posting says "experience with MySQL/PostgreSQL required," they're asking about DBMS experience — meaning you know how to write queries, design schemas, and manage data through that specific software. This course is training you directly for that.

---

## 8. Quick-Reference Summary (For Exam Cramming)

- **Data** → raw facts. Becomes **information** once processed.
- **3 data types:** Structured (tables), Semi-structured (JSON/XML), Unstructured (files, images, video).
- **3 storage considerations:** Complexity, Scalability, Flexibility.
- **4 things that go wrong:** Validation, Security, Recovery, Performance.
- **3 database types:**
  - Hierarchical = tree, one parent per child (file systems)
  - Relational = tables + keys, strong consistency (banking, university records)
  - NoSQL = flexible/scalable, for unstructured/semi-structured big data (social networks, catalogs)
- **DBMS ≠ Database.** DBMS is the software (MySQL); Database is the actual organized data.

---

## 9. Practice Questions to Test Yourself

1. Is a JSON file returned by a weather API structured, semi-structured, or unstructured data?
2. Why would a bank *never* choose a NoSQL database for its core account-balance system?
3. What's the difference between a primary key and a foreign key? Give an example using two tables.
4. Name one real failure caused by poor **security** in data storage, and one caused by poor **recovery** planning.
5. You're designing a system for an online bookstore where every book has different attributes (fiction has "genre," textbooks have "edition/ISBN"). Which database type fits best, and why?

*(Try answering these from memory before checking back against the notes above — that's the fastest way to actually retain this for the exam.)*

---

**Next step:** Send me Lecture 3 whenever you're ready and I'll build out these notes the same way, plus I can link the concepts together as the course progresses so you're building one connected picture instead of isolated lecture summaries.
