---
name: pgvector-enterprise-setup
description: Set up local Postgres with pgvector for enterprise self-hosted deployment. Use when creating a pgvector-enabled Postgres container, defining RLS policies, creating restricted read-only roles (brain_reader), seeding data from CSVs, and setting up automated backups (pg_dump + WAL archiving).
---

# pgvector Enterprise Setup

## Container

```yaml
postgres:
  image: pgvector/pgvector:pg16
  environment:
    - POSTGRES_USER=${POSTGRES_USER}
    - POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
    - POSTGRES_DB=${POSTGRES_DB}
  ports:
    - "5433:5432"  # avoid host port conflicts
  volumes:
    - postgres_data:/var/lib/postgresql/data
  healthcheck:
    test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}"]
```

## Schema steps

```bash
# 1. Create schema
docker compose exec -T postgres psql -U $POSTGRES_USER -d $POSTGRES_DB < 1_create_tables.sql

# 2. Import CSVs
docker compose exec -T postgres psql -U $POSTGRES_USER -d $POSTGRES_DB \
  -c "\COPY table_name FROM STDIN WITH (FORMAT csv, HEADER true)" < file.csv

# 3. Seed data
docker compose exec -T postgres psql -U $POSTGRES_USER -d $POSTGRES_DB < 2_load_sample_company.sql
```

## Security pattern

- RLS on ALL tables
- `brain_reader` role: SELECT-only on specific tables, `statement_timeout = '5s'`
- Admin user for n8n workflows, brain_reader for AI SQL tool
- `security_invoker = true` on views exposed to restricted roles
- Auto-generate brain_reader password at setup, store in secrets manager

## Backups

```bash
# pg_dump daily + WAL archiving to S3/object storage
pg_dump -U postgres -d atliq_brain | gzip > backup_$(date +%F).sql.gz
```
