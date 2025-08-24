-- =========================================================================
--  PostgreSQL CI - DDL
--  Open Source, MIT License. See LICENSE for details.
--  Schema: ${SCHEMA_NAME} | Extensions: PostGIS, pgTAP, pgRouting, postgis-raster
--  Processed by process-sql.py for placeholder replacement.
-- =========================================================================

SET search_path TO "SCHEMA_NAME", public;


-- Users table
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    username TEXT NOT NULL UNIQUE,
    email TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Places table (spatial)
CREATE TABLE IF NOT EXISTS places (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    location GEOMETRY(Point, 4326) NOT NULL,
    owner_id INTEGER REFERENCES users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Areas table (spatial)
CREATE TABLE IF NOT EXISTS areas (
    id SERIAL PRIMARY KEY,
    label TEXT,
    boundary GEOMETRY(Polygon, 4326) NOT NULL,
    owner_id INTEGER REFERENCES users(id)
);

-- Visits table (relational, non-spatial)
CREATE TABLE IF NOT EXISTS visits (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    place_id INTEGER REFERENCES places(id),
    visited_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Add spatial indexes
CREATE INDEX IF NOT EXISTS idx_places_location ON places USING GIST (location);
CREATE INDEX IF NOT EXISTS idx_areas_boundary ON areas USING GIST (boundary);

