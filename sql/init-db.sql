-- =========================================================================
--  PostgreSQL CI - Init DB Script
--  Open Source, MIT License. See LICENSE for details.
--  Schema: ${SCHEMA_NAME} | Extensions: PostGIS, pgTAP, pgRouting, postgis-raster
--  Processed by process-sql.py for placeholder replacement.
-- =========================================================================

CREATE SCHEMA IF NOT EXISTS "SCHEMA_NAME";

CREATE EXTENSION IF NOT EXISTS postgis; -- PostGIS is used for spatial data
-- Note: postgis_raster and pgrouting are not available in this PostGIS build
-- CREATE EXTENSION IF NOT EXISTS postgis_raster; -- pgRaster is used for raster data  
-- CREATE EXTENSION IF NOT EXISTS pgrouting; -- pgRouting is used for routing
CREATE EXTENSION IF NOT EXISTS pgtap; -- pgTAP is used for testing
