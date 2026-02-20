# YouTube Script: Intro to Typesense

**Target length:** ~8–12 minutes  
**App:** Cities search — same UI, three backends (CSV, SQLite, Typesense)

---

## Part 1: What is Typesense? (1–2 min)

**[Screen: Title card or simple slide]**

> "In this video we’ll do a quick intro to **Typesense**: what it is, how to get a toy app running, and why it’s a great fit when you need fast, typo-tolerant search."

**What is Typesense?**

> "**Typesense** is an open-source search engine. Think of it like having a dedicated search service for your app — one that’s built for speed and relevance.
>
> - It’s **fast**: typically single-digit millisecond search, even on large datasets.
> - It’s **typography-friendly**: fuzzy search, so small typos still return good results.
> - It’s **simple**: HTTP API, no heavy cluster to run; you can start it with Docker in one command.
> - It’s **open source**, so you can self-host or use Typesense Cloud.
>
> If you’ve used Elasticsearch or Algolia, Typesense sits in that space — but with a focus on being easy to run and integrate. We’ll see that in the app."

**[Transition]**

> "We’ll use a small Rails app that searches a list of cities. The same UI can talk to three different backends: a CSV file, SQLite, and Typesense. That lets us compare them side by side."

---

## Part 2: Get the app running (2–3 min)

**[Screen: Terminal + repo]**

**Prereqs (mention briefly):**

> "You’ll need Ruby, Bundler, and Docker (only for Typesense). If you don’t have the repo yet, clone it and step into the backend directory."

**Commands to show:**

```bash
# If cloning:
# git clone <repo-url>
# cd be

cd /path/to/be
```

**Install dependencies:**

> "Install Ruby dependencies with Bundler. The project uses a local vendor path so you don’t need sudo."

```bash
make setup
# or: BUNDLE_PATH=vendor/bundle bundle install
```

**Start the Rails server:**

> "Start the app. By default it reads cities from a CSV file — no database or Typesense required yet."

```bash
make start
# or: bundle exec rails server -b 0.0.0.0
```

**[Browser: http://localhost:3000]**

> "Open the app in the browser. You’ll see a cities list, search box, and filters for country and subcountry. At the top there are four buttons: **CSV**, **SQLite**, **Typesense**, and **All**. We’ll use those to switch backends and compare."

**Optional: start Typesense (for later):**

> "To use the Typesense backend, we need the Typesense server. The project includes Docker Compose:"

```bash
# In another terminal, from the same project directory:
make up
# or: docker compose up -d
```

> "That starts Typesense on port 8108 with a default API key. The app is already configured to talk to it. Once it’s up, the **Typesense** and **All** buttons will work."

---

## Part 3: See the three backends in action (3–4 min)

**[Browser: app with CSV selected]**

**CSV backend:**

> "With **CSV** selected, every search reads the CSV from disk and filters in Ruby. It’s the simplest approach — no extra services — but it doesn’t scale.
>
> Try searching for a city, e.g. **London**. Notice the result count and the **query time in milliseconds** under the filters. For a small file it’s okay; for tens of thousands of rows it gets slow, and there’s no typo tolerance — you have to spell the name right."

**[Switch to SQLite]**

**SQLite backend:**

> "Click **SQLite**. The app loads the same CSV into an **in-memory SQLite** database with indexes on name, country, and subcountry. Queries use `LIKE` and indexes.
>
> Search again for **London**. You should see a **lower query time** than CSV. SQLite is great for structured filters and exact or prefix matches, but it’s still literal: **Londn** or **Londoon** won’t match **London**."

**[Switch to Typesense]**

**Typesense backend:**

> "Now click **Typesense**. The first request may take a moment — the app creates a **cities** collection and imports the CSV into Typesense. After that, searches go to the Typesense server.
>
> Search for **London** again. You should see **low millisecond** times. Then try a typo: **Londn** or **Londoon**. Typesense still finds **London** — that’s fuzzy search. You can also combine terms, e.g. **London UK** or **Tokyo Japan**. Typesense is built for this."

**Quick recap:**

> "So we have: **CSV** = simple but slow and no typo tolerance; **SQLite** = faster, indexed, but exact match; **Typesense** = fast + typo-tolerant + multi-field search."

---

## Part 4: Compare all three at once (1–2 min)

**[Browser: click “All”]**

> "Click **All**. The app runs the **same search** against all three backends and shows the timings side by side: CSV, SQLite, and Typesense.
>
> Run a few searches — e.g. **New York**, **Paris**, **Berlin**. You’ll see **Typesense** consistently fast, often the lowest ms. SQLite is usually next, and CSV the slowest. On bigger data the gap would be much larger.
>
> So: for a quick prototype, CSV or SQLite might be enough. When you care about **speed**, **typos**, and **relevance**, Typesense (or a similar search engine) is the right tool."

---

## Part 5: Wrap-up (1 min)

**What we did:**

> "We covered **what Typesense is** — a fast, typo-tolerant, open-source search engine — and got a **toy Rails app** running that uses CSV, SQLite, and Typesense for the same cities dataset. We compared the three and saw Typesense’s speed and fuzzy search in action."

**Where to go next:**

> "In your own project you’d define a schema, index your documents, and call the search API — same idea as in this app. The Typesense docs and the code in this repo — especially **CitiesSourceTypesense** and the **cities** collection setup — are a good next step.
>
> If this was useful, like and subscribe. Thanks for watching."

---

## Cheat sheet for recording

| Step | Action | What to say (short) |
|------|--------|---------------------|
| 1 | Show repo/terminal | "We’ll use this Rails app that searches cities with three backends." |
| 2 | `make setup` | "Install dependencies with make setup." |
| 3 | `make start` | "Start the Rails server." |
| 4 | Open localhost:3000 | "Here’s the UI: search, filters, and CSV / SQLite / Typesense / All." |
| 5 | (Optional) `make up` | "Start Typesense with Docker so we can use that backend." |
| 6 | CSV: search "London" | "CSV is simple but slow and no typo tolerance." |
| 7 | SQLite: search "London" | "SQLite is faster and indexed but exact match only." |
| 8 | Typesense: "London", then "Londn" | "Typesense is fast and handles typos." |
| 9 | Click "All", run 2–3 searches | "All three run at once; Typesense is consistently fastest." |
| 10 | Outro | "Recap + point to docs and code for next steps." |

---

## Optional B-roll / callouts

- **Code:** Quick shot of `app/services/cities_source_typesense.rb` — `client.collections[COLLECTION].documents.search(...)` and `create_and_seed_collection`.
- **Code:** `docker-compose.yml` — single Typesense service, port 8108, API key.
- **UI:** Highlight the “X ms” and “CSV / SQLite / Typesense” timing line when on “All”.

---

## Environment (for reference)

- **Rails server:** `make start` → http://0.0.0.0:3000 (root = cities index).
- **Typesense:** `make up` → `localhost:8108`, API key `xyz` (see `docker-compose.yml` and `CitiesSourceTypesense`).
- **Data:** `world-cities.csv` in project root (~63k rows).
