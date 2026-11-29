# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A music album recommender: the user searches for an album, picks one, and gets similar albums via content-based filtering (TF-IDF over genres + tags, cosine similarity). Data is MusicBrainz-derived and lives in Postgres.

## Commands

Backend (`backend/`, Flask, Python):
```bash
pip install -r backend/requirements.txt
cd backend && python app.py            # dev server on :5000 (debug)
cd backend && gunicorn app:app         # production-style
psql ... -f backend/indexes.sql        # idempotent; create join-table indexes
```
Needs `backend/.env` with `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_HOST`, `DB_PORT`.

Frontend (`frontend/`, React 19 + Vite):
```bash
cd frontend && npm install
npm run dev        # Vite dev server
npm run build
npm run lint       # ESLint
```
Needs `VITE_API_URL` (e.g. `http://localhost:5000`) in `frontend/.env`.

There are no tests in either half.

## Architecture

**Backend** — `backend/app.py` has three POST JSON endpoints; each opens a fresh psycopg2 connection via `getDB()` (no pool — one was removed deliberately) and closes it in `finally`:
- `/search-albums` `{query}` → ILIKE on `release_groups.title`, max 20.
- `/get-release-group-metadata` `{releaseGroupId}` → album, artist, genres, tags.
- `/get-recommendations` `{id}` → two-stage recommendation:
  1. SQL pre-filter: albums sharing any genre/tag with the chosen one, ranked by shared genre count then shared tag count, `LIMIT 200` candidates (with their full genre/tag arrays). The chosen album is then removed from the list.
  2. `recommender.recommend()` TF-IDF-vectorizes "tags + genres" text for the chosen album and the candidates, ranks by cosine similarity, returns the top 20.

IDs crossing the API are MusicBrainz UUIDs (`musicbrainz_id`), not internal integer `id`s.

Schema (inferred from queries): `release_groups(id, musicbrainz_id, title, release_date, artist_id)`, `artists(id, musicbrainz_id, name)`, `genres(id, name)`, `tags(id, name)`, and link tables `release_group_genres` / `release_group_tags`. The link tables are large (~3M rows) — query changes touching them should keep using the indexes in `indexes.sql`.

**Frontend** — `src/services/api.js` wraps the backend calls (`VITE_API_URL` base) and fetches covers directly from coverartarchive.org. Nearly all state and flow lives in `src/context/SearchContext.jsx` (`SearchProvider` / `useSearch`): search, lazy per-result cover loading, and `handleMediaClickOnSearch` which navigates to `/recommendations` then fetches metadata and recommendations. Pages (`Home`, `Recommendations`) and `components/Search.jsx` just consume the context.

Deployment: frontend has a Vercel SPA rewrite config (note the filename is `versel.json`, which Vercel won't pick up unless renamed to `vercel.json`).
