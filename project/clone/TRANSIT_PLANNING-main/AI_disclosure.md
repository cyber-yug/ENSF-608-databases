# AI disclosure — Group 12 (ITPMS)

ENSF 608 allows generative AI when it is disclosed (Project Description, section 10).
Each member describes the tools they used, what for, and how they reviewed the result.
Everything below was reviewed, run and understood by the member before it was submitted.

## Fernando Javier Rios Lucia

**Tools:** Claude (Anthropic) OPUS 5.5

- First used to perform an overall mid check after the project check in. Gave suggestions and feedback, not everything was implemented or correct, it was analyzed first and then proceeded with the changes we considered important.
    - Normalization report was not up to date with the current decisions so it was updated
- Learned new concepts like OVERRIDING SYSTEM VALUE, PostGIS, CROSS JOIN, CROSS JOIN LATERAL, ROLLBACK and more
- The gap between my SQL knowledge and some of my teammates was wide enough for me not to understand their code, so after my teammates tried to explain I also used AI to get a more detailed explanation of the SQL code.
- Used for repetitive tasks to speed up process. Tests were designed and generated manually for first attributes. AI filled out the rest of the attributes following the same pattern to avoid writing 146 lines of practically the same code.
- Output for each test recorded in a log in `TestCases.xlsx` for the LLM to format into a table.
- Reviewed `ITPMS_Questions_Queries_.docx` and helped with the formatting of the file.
- Helped as a complementary scrum master. We implemented some parts of the Agile SCRUM framework to the project to help us deliver the project on time and track the workload. We did not implement the entire framework as time was limited to implement a role for scrum master.
- Final review of the project for it to find any missing gaps.

## Yug Dipakkumar Patel

**Tools:** Claude (Anthropic) OPUS 5.5, ChatGPT 6.2

- Mainly for brainstorming, discussing ideas, and understanding different ways to approach project tasks.
- To understand PostgreSQL, Neon, PostGIS, and how database migrations work.
- To clear my doubts regarding database normalization, functional dependencies.
- Took guidance on setting up the local database environment in pgAdmin and performing the feasibility test.
- Discussed ideas for organizing migration and undo scripts and maintaining database migration history.
- To understand the concept of triggers and helper functions in data migration and how they help maintain the migration history.
- Asked for explanations of SQL errors, identify possible reasons behind them, and explore ways to resolve them.
- Took suggestions on how to test and verify the database and migration workflow.
- To review my understanding, identify possible gaps in my work, and improve my project documentation.
- For finding the real Calgary datasets and for taking ideas that how we can filter data from the source datasets we got from the Calgary website.

## Ying Tao

**Tools:** ChatGPT 6.2, Claude (Anthropic) OPUS 5.5

- Mainly to discuss some issues or topics not clear enough for me
- Brainstorming when I needed to implement or modify existing items in the project
- Typing the code and correct my syntax ( the ideas/thoughts come from me)
- Polish/paraphrase my English to improve the writing level for cleared explanations
- Review codebase to see if there is any inconsistency

## Tirth Shaileshkumar Parmar

**Tools:** OpenAI Codex

- Used Codex to understand how our Python script turned Calgary Transit schedules into seed data and how it generated passenger counts and cancellations.
- Used Codex to investigate Ying’s finding about trips over capacity. I reviewed its comparison of the original and updated seed files, which showed that the number of trips over capacity went from 89 to 0.
- Used Codex to compare the SQL constraint tests with the results recorded in `TestCases.xlsx`. It suggested additional test cases and drafted a SQL query to check vehicle capacity.
- Used Codex to review how Q01 and Q02 measure access from a community centre and how Q09 reports the population of communities where stops lack key features.

