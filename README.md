# 🐾 Tails & Tales — AI-Powered Pet Diary

A full-stack pet diary application that combines traditional CRUD functionality with semantic search, RAG-based diary question answering, title generation, and translation.

Built with a modern PERN-style architecture and extended with embeddings-based retrieval and Gemini answer generation.
## Demo
![tails_tales](./client/public/tails-tales.gif)

## ✨ Features
### 🐾 Accounts & Pet Profiles
- Public landing page with registration and login links
- Email and password registration, login, and logout
- Password hashing and database-backed sessions with an HTTP-only cookie
- Restore the signed-in session and load linked pets on refresh
- Automatically sign in after registration and redirect to `/entries`
- Create a pet profile when an account has no pets

### 📝 Core Diary Features
- Create, view, edit, and delete diary entries
- Edit titles and content directly on the detail page with Save and Cancel controls
- Restore saved content on cancel and preserve drafts when an update fails

### 📅 Calendar & Browsing
- Browse months and select a date to filter diary entries
- Highlight dates with diary entries, with distinct styles for today and the selected date
- Use **Today** to return to the current month and select today's entries
- Use **All dates** to clear the date filter while preserving any active search
- Combine date filtering with semantic search results
- View the calendar beside entry cards on desktop, with a stacked layout on smaller screens

### 🤖 AI Features
- ✨ AI Title Suggestion
- 🌐 Content Translation
- 🔍 Semantic Search (NEW 🚀)
    - Search diary entries by meaning, not keywords
    - Uses embeddings + cosine similarity
- 🐾 Diary Q&A (RAG)
    - Open a chat window using the paw-shaped launcher on signed-in pages
    - Ask questions about the selected pet's diary and view generated answers
    - Preserve completed messages when closing and reopening the window; messages are not stored across page reloads
    - Display loading and error states during requests
    - Verify pet ownership before retrieving diary records for answers
    
### Embedding Pipeline
- Generate embeddings when creating entries
- Regenerate embeddings on the server when updating entries, using the submitted content instead of client-supplied vectors
- Backfill embeddings for existing data
- MiniLM-based embedding model

## 🏗️ Tech Stack

### Frontend
- React (Vite)
- TailwindCSS
- Context API + Hooks
### Backend
- Node.js + Express
### AI 
- MiniLM embeddings via JavaScript and Hugging Face Transformers.js
- Cosine similarity for ranking
- Gemini via the Google Gen AI JavaScript SDK for diary answers and title suggestions
- Python for offline retrieval evaluation and the TF-IDF baseline
### Database
- PostgreSQL + pgvector


## 🔍 Semantic Search Flow
1. User enters search query
2. Query is converted into embedding
3. Compare with stored embeddings (cosine similarity)
4. Return top 6 most relevant entries

## 🐾 Diary Q&A Flow (RAG)

1. The signed-in user submits a question for the selected pet.
2. The server validates the question and verifies that the pet belongs to the user.
3. The question is embedded, and up to six diary entries with embeddings are retrieved using cosine similarity.
4. Entry titles, dates, and content are assembled into context and sent to Gemini with the question.
5. The generated answer is returned to the chat window. If no entries are retrieved, the server returns a fallback message without calling Gemini.

The model is instructed to use only the supplied records, acknowledge insufficient information, and answer in the question's language. These instructions do not guarantee factual accuracy.

### Current limitations
- Questions are processed independently; previous chat messages are not sent to the model.
- Answers do not yet include clickable diary citations.
- Retrieval ranks entries without a relevance cutoff, so unrelated questions can still retrieve records.
- Selected entries cannot establish complete counts or summaries of all diary history.
- Chat history is held in frontend memory and is not separated by pet when switching pets.
- The search evaluation below measures retrieval only, not generated-answer quality.

## 📊 Search Evaluation

An offline evaluation compares MiniLM semantic retrieval with a default TF-IDF keyword baseline using **51 synthetic English diary entries and 46 labeled queries**. Both methods search diary content and return the top six results. JavaScript generates semantic rankings using the application's embedding function; Python generates the TF-IDF baseline and analyzes both runs.

| Metric      | Semantic search | TF-IDF baseline |
| ----------- | --------------- | --------------- |
| Recall@6    | 0.9500          | 0.8750          |
| MRR@6       | 0.8217          | 0.7417          |
| Precision@6 | 0.1750          | 0.1625          |

Metrics are averaged over **40 answerable queries**. Semantic search improves Recall@6 by **7.5 percentage points** on this dataset. The six no-answer queries are excluded; abstention performance has not been measured.

Error analysis shows complementary behavior: semantic retrieval finds relevant entries for four queries that TF-IDF misses, while TF-IDF retrieves a homecoming greeting missed by semantic search. Both methods miss a query about not wanting to play with a favorite toy.

These results describe a small synthetic development dataset with provisional relevance labels, not a held-out benchmark or real-user performance. Evaluation runs in memory without PostgreSQL and does not test database filtering.

Generate a comparison report from the saved results using Python 3 (no extra dependencies):

```bash
python3 evaluation/run.py --from-saved
```

Reports are written to `evaluation/reports/report.md` and `report.json`. CI publishes the comparison in Actions Summary and uploads it as an artifact. After installing the evaluation dependencies, run `python3 evaluation/run.py` to regenerate both methods; full evaluation is also available through the CI workflow’s manual trigger. Saved-results analysis does not test current model behavior.

See the [evaluation README](./evaluation/README.md) for data, relevance criteria, dependencies, commands to regenerate results, and detailed failure analysis.

## Selenium End-to-End Test Automation

Four JavaScript tests use Selenium WebDriver and Chrome to exercise the React app against the Express API and a local PostgreSQL test database.

| Test                               | What it verifies                                                                                               |
| ---------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| UI-01 · Sign-in and sign-out       | The session survives a page refresh, and revisiting the diary after sign-out redirects to login.               |
| UI-02a · Edit and persist          | Changes to a diary entry's title and story survive a page refresh.                                             |
| UI-07 · Cancel an edit             | Cancel restores the original title and story immediately, and both remain after refresh.                       |
| UI-08 · Recover from a failed save | After a simulated HTTP 500, both draft fields remain intact. Retrying through the real API saves both changes. |

All four tests pass locally. The GitHub Actions E2E job currently installs dependencies and runs syntax checks.

After following the [E2E setup instructions](./e2e/README.md), run the suite from the repository root:

```sh
npm --prefix e2e test
```

See the [test plan](./e2e/TestPlan.md) for coverage and status.

## 📦 API Endpoints
### Authentication
| Method | Endpoint             | Purpose                                 | Login required                            |
| ------ | -------------------- | --------------------------------------- | ----------------------------------------- |
| POST   | `/api/auth/register` | Create an account                       | No                                        |
| POST   | `/api/auth/login`    | Sign in and set the session cookie      | No                                        |
| POST   | `/api/auth/logout`   | Delete the session and clear the cookie | No; clears an existing session if present |
| GET    | `/api/auth/me`       | Get the signed-in user                  | Yes                                       |

### Pet Profiles
| Method | Endpoint    | Purpose                                 | Login required |
| ------ | ----------- | --------------------------------------- | -------------- |
| GET    | `/api/pets` | List the current user’s pets            | Yes            |
| POST   | `/api/pets` | Create a pet linked to the current user | Yes            |

All entry, pet-entry, and AI endpoints below also require a valid session cookie. Unauthenticated requests return `401`.

### Entries
>GET /api/entries/:id   
>PUT /api/entries/:id → update an entry and regenerate its embedding\
>DELETE /api/entries/:id

### Pet Entries
>GET /api/pets/:petId/entries  
>POST /api/pets/:petId/entries

### AI
>POST /api/ai/title → generate title suggestions    
>POST /api/ai/translate → translate content    
>POST /api/ai/:petId/search → semantic search<br>
>POST /api/ai/:petId/ask → answer a question using the pet's diary

The question-answering endpoint accepts:

```json
{ "question": "What outdoor activities does my pet enjoy?" }
```

It returns an answer string in `data`:

```json
{ "success": true, "data": "An answer based on retrieved diary records." }
```

Blank or non-string questions return `400`. Pets that do not belong to the signed-in user return `404`.


## 🎯 Future Improvements
- 🔜 Diary citations and retrieval relevance filtering for Q&A
- 🔜 Conversation-aware follow-up questions and pet-specific chat history
- 🔜 Generated-answer evaluation
- 🔜 Emotion / mood analytics dashboard
- 🔜 Image generation for diary covers
- 🔜 Better ranking (re-ranking / hybrid search)

## 💡 Key Learnings
- Designing AI features on top of CRUD apps
- Working with embeddings + vector databases
- Building a RAG pipeline that combines pet-scoped retrieval with model-generated answers
- Error handling with handler


## Try Tails & Tales locally with Docker

Clone this repository and run the following commands from its root. You'll need Docker with Compose and Node.js to run the app.

```sh
cp server/.env.example server/.env
```

Start PostgreSQL and pgvector:

```sh
docker compose up -d --wait
```

On first startup, Docker initializes an empty database with the app schema. The database accepts password-free connections on the host's loopback address for local development. Update the database settings in `server/.env` to match:

```dotenv
PGHOST=127.0.0.1
PGPORT=5433
PGUSER=tails_tales
PGDATABASE=pet_diary_db
```

If port 5433 is in use, copy `.env.example` to `.env`, choose a free `DB_PORT`, and use the same port as `PGPORT`. Remove any `db_connection` override so the API uses these settings. Set `GEMINI_API_KEY` for title suggestions and diary Q&A, and `TRANSLATE_API_KEY` for translation.

Start the API and client in separate terminals from the repository root:

```sh
npm --prefix server ci
npm --prefix server run dev
```

```sh
npm --prefix client ci
npm --prefix client run dev
```

Open the local URL printed by Vite, register an account, and create your first pet profile. Run `docker compose down` to stop PostgreSQL while keeping your local data.

## How to start without Docker

### 1. Clone repository

```shell
git clone https://github.com/shuwangs/tails_tales.git
cd tails_tales
```

### 2. Install PostgreSQL

Make sure PostgreSQL (version 14 or later) is installed and running.
### 3. Install pgvector extension
Refer to the pgvector documentation for more details:
https://github.com/pgvector/pgvector
#### For macOS and Linux
```bash
cd /tmp
git clone --branch v0.8.2 https://github.com/pgvector/pgvector.git
cd pgvector
make
make install # may need sudo
```

#### For Windows
```bash
set "PGROOT=C:\Program Files\PostgreSQL\18"
cd %TEMP%
git clone --branch v0.8.2 https://github.com/pgvector/pgvector.git
cd pgvector
nmake /F Makefile.win
nmake /F Makefile.win install
```

### 4. Create database
```bash
createdb pet_diary_db
```
Or replace `pet_diary_db` with your preferred database name.

### 5. Initialize the database
For a new database, run the schema from the repository root:

```bash
psql -d pet_diary_db -f server/db/schema.sql
```

**Warning:** `schema.sql` drops and recreates the application tables. For an existing database using the earlier schema, apply the authentication migration instead:

```bash
psql -d pet_diary_db -f server/db/migrations/001_email_auth.sql
```

### 6. Configure environment variables
From the repository root:

```bash
cp server/.env.example server/.env
```

Edit `server/.env` with your PostgreSQL connection settings (`PGHOST`, `PGUSER`, `PGDATABASE`, and `PGPORT`), `GEMINI_API_KEY`, and `TRANSLATE_API_KEY`. Set `PGDATABASE=pet_diary_db` to match the database created above, or use your chosen database name consistently. The backend also supports a `db_connection` connection string instead of the individual PostgreSQL settings.

`GEMINI_API_KEY` is used for title suggestions and diary Q&A. The diary answer generator currently sets its model in `server/utils/diaryAnswerGenerator.js`. Q&A retrieves only entries with stored embeddings; existing entries without embeddings need to be backfilled before they can be used as context.

The server reads `LISTENING_PORT` and defaults to `3001`; the example file currently calls this variable `LISTEN_PORT`, so rename it in your local `.env` if you need to set a custom port. The client’s development proxy targets port `3001` by default.
### 7. setup client and server dependencies
make sure you are in server folder
```bash
cd server
npm install
npm run dev
```
Switch to client folder
```bash
cd client
npm install
npm run dev
```

--- 

## 👤 Author

Shu Wang 
[Github](https://github.com/shuwangs)
[LinkedIn](https://www.linkedin.com/in/shuuwang/)
