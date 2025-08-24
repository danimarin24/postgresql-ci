# Multi-stage build for PostgreSQL with pgTAP and PostGIS
ARG PG_VERSION=16
FROM postgis/postgis:${PG_VERSION}-3.4-alpine

# Install dependencies for pgTAP and pg_prove
RUN apk add --no-cache \
    build-base \
    perl \
    perl-dev \
    git \
    python3 \
    py3-pip \
    perl-app-cpanminus

# Install pgTAP
RUN git clone https://github.com/theory/pgtap.git /tmp/pgtap \
    && cd /tmp/pgtap \
    && make \
    && make install \
    && rm -rf /tmp/pgtap

# Install pg_prove (TAP test runner)
RUN cpanm --notest TAP::Parser::SourceHandler::pgTAP

# Create directory for custom scripts
RUN mkdir -p /scripts /sql-processed && chmod 777 /sql-processed

# Copy initialization scripts from the correct paths
COPY scripts/init-db.sh /docker-entrypoint-initdb.d/
COPY scripts/process-sql.py /scripts/

# Make scripts executable
RUN chmod +x /docker-entrypoint-initdb.d/init-db.sh
RUN chmod +x /scripts/process-sql.py

# Set environment variables
ENV POSTGRES_DB=testdb
ENV POSTGRES_USER=postgres
ENV POSTGRES_PASSWORD=postgres
ENV SCHEMA_NAME=public
