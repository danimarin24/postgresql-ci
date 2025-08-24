-- =========================================================================
--  PostgreSQL CI - Fake Data
--  Open Source, MIT License. See LICENSE for details.
--  Schema: ${SCHEMA_NAME} | Extensions: PostGIS, pgTAP, pgRouting, postgis-raster
--  Processed by process-sql.py for placeholder replacement.
-- =========================================================================

SET search_path TO "SCHEMA_NAME", public;

-- Insert fake users
INSERT INTO users (username, email) VALUES
    ('alice', 'alice@example.com'),
    ('bob', 'bob@example.com'),
    ('carol', 'carol@example.com');

-- Insert fake places
INSERT INTO places (name, location, owner_id) VALUES
    ('Central Park', ST_SetSRID(ST_MakePoint(-73.9654, 40.7829), 4326), 1),
    ('Golden Gate Bridge', ST_SetSRID(ST_MakePoint(-122.4783, 37.8199), 4326), 2),
    ('Eiffel Tower', ST_SetSRID(ST_MakePoint(2.2945, 48.8584), 4326), 3);

-- Insert fake areas
INSERT INTO areas (label, boundary, owner_id) VALUES
    (
        'Manhattan',
        ST_SetSRID(ST_GeomFromText('POLYGON((
            -74.0170 40.7057,
            -73.9712 40.7831,
            -73.9496 40.7968,
            -73.9306 40.8700,
            -73.9090 40.8700,
            -73.9339 40.8007,
            -73.9460 40.7841,
            -73.9737 40.7648,
            -74.0170 40.7057
        ))'), 4326),
        1
    ),
    (
        'San Francisco Bay',
        ST_SetSRID(ST_GeomFromText('POLYGON((
            -122.5149 37.7081,
            -122.3570 37.8324,
            -122.3569 37.7081,
            -122.5149 37.7081
        ))'), 4326),
        2
    );

-- Insert fake visits
INSERT INTO visits (user_id, place_id, visited_at) VALUES
    (1, 2, now() - interval '2 days'),
    (2, 1, now() - interval '1 day'),
    (3, 3, now() - interval '3 hours'),
    (1, 3, now() - interval '5 hours');
