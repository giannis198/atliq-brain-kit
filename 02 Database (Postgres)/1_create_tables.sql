-- =====================================================================
-- AtliQ Second Brain: Postgres schema (pgvector)
-- Run once against the local Postgres container:
--   docker compose exec postgres psql -U $POSTGRES_USER -d $POSTGRES_DB -f /path/to/1_create_tables.sql
-- Or via any Postgres client connected to localhost:5432.
-- Then import the 4 CSVs from "sales data (CSV)" via COPY or pgAdmin,
-- then run 2_load_sample_company.sql.
-- Safe to re-run: everything uses "if not exists" or "or replace".
-- =====================================================================

create extension if not exists vector;

-- ---------------------------------------------------------------------
-- 1. MEMORY: knowledge chunks (used by n8n's Postgres Vector Store node)
--    The node expects exactly: id, content, metadata, embedding.
--    The embedding column has no fixed size on purpose, so Gemini (768 or
--    3072 dims) or any other embedding model works without schema edits.
--    No vector index: at demo scale (a few thousand chunks) a full scan
--    takes milliseconds. Add an HNSW index only if you fix the dimension.
-- ---------------------------------------------------------------------
create table if not exists documents (
  id        bigserial primary key,
  content   text,
  metadata  jsonb not null default '{}'::jsonb,
  embedding vector
);
create index if not exists documents_metadata_gin on documents using gin (metadata);
create index if not exists documents_source_id on documents ((metadata->>'source_id'));

-- metadata keys written by the Learn workflow (W1):
--   source       'drive' | 'slack' | 'owner_answer' | 'teach'
--   source_id    Drive file id, or slack channel + thread ts
--   title        doc name or "#sales thread, 14 Mar 2026"
--   url          link back to the original
--   department   sales | marketing | finance | leadership | hr | product | company
--   readers      'all' or a comma list of roles, e.g. 'finance,leadership'
--   doc_type     'official' (Drive policy/agreement) | 'chat' (Slack) | 'memory' (taught)
--   updated_at   ISO date of the source, used by the conflict rule (newer wins)

-- ---------------------------------------------------------------------
-- 2. SEARCH with permissions.
--    n8n passes filter = {"role": "<asker role>"} (set by the workflow
--    from the people table, never by the model). Any other keys in filter
--    are matched exactly against metadata.
--    role = null means "no permission filter". Only the Search sub-workflow
--    uses that, and only to COUNT restricted hits, never to show them.
-- ---------------------------------------------------------------------
create or replace function match_documents (
  query_embedding vector,
  match_count int default 8,
  filter jsonb default '{}'::jsonb
) returns table (id bigint, content text, metadata jsonb, similarity float)
language plpgsql stable
as $$
#variable_conflict use_column
declare
  asker_role text := filter->>'role';
  rest jsonb := filter - 'role';
begin
  return query
  select d.id, d.content, d.metadata,
         1 - (d.embedding <=> query_embedding) as similarity
  from documents d
  where d.metadata @> rest
    and (
      asker_role is null
      or d.metadata->>'readers' = 'all'
      or asker_role = any (string_to_array(replace(d.metadata->>'readers', ' ', ''), ','))
    )
  order by d.embedding <=> query_embedding
  limit match_count;
end;
$$;

-- ---------------------------------------------------------------------
-- 3. PEOPLE and ROLES (who is asking decides what they can see)
--    Fill slack_user_id for the real Slack accounts you demo with.
--    Roles: intern, staff, sales, marketing, finance, leadership
-- ---------------------------------------------------------------------
create table if not exists people (
  id             serial primary key,
  name           text not null,
  title          text,
  department     text,
  role           text not null default 'staff'
                 check (role in ('intern','staff','sales','marketing','finance','leadership')),
  slack_user_id  text unique,
  email          text,
  soul           text,   -- the person's "soul file": role, what they care about, how they like answers
  active         boolean not null default true
);
alter table people add column if not exists soul text;

create table if not exists department_owners (
  department     text primary key,
  owner_name     text not null,
  owner_slack_id text            -- who gets the "can you answer this?" DM
);

-- ---------------------------------------------------------------------
-- 4. IMPROVE loop: questions the brain could not answer
-- ---------------------------------------------------------------------
create table if not exists unanswered_questions (
  id            bigserial primary key,
  asked_at      timestamptz not null default now(),
  asked_by      text,              -- slack user id
  question      text not null,
  department    text,
  slack_channel text,
  slack_thread  text,
  status        text not null default 'open' check (status in ('open','answered','dismissed')),
  answer        text,
  answered_by   text,
  answered_at   timestamptz
);

-- ---------------------------------------------------------------------
-- 5. ACT: decisions logged from Slack or an MCP client (after approval)
-- ---------------------------------------------------------------------
create table if not exists decisions (
  id           bigserial primary key,
  decided_at   timestamptz not null default now(),
  title        text not null,
  detail       text,
  department   text,
  proposed_by  text,
  approved_by  text,
  source       text,               -- 'slack' | 'mcp'
  status       text not null default 'approved'
);

-- ---------------------------------------------------------------------
-- 6. HEALTH: nightly accuracy check
-- ---------------------------------------------------------------------
create table if not exists eval_questions (
  id            serial primary key,
  question      text not null,
  asker_role    text not null default 'leadership',
  must_match    text[] not null,   -- every regex must match the answer (case-insensitive)
  must_not      text[] default '{}', -- no regex here may match
  why           text
);

create table if not exists eval_runs (
  id          bigserial primary key,
  run_at      timestamptz not null default now(),
  question_id int references eval_questions(id),
  answer      text,
  passed      boolean,
  missing     text[]
);

-- ---------------------------------------------------------------------
-- 7. SYNC bookkeeping: last time each source was read
-- ---------------------------------------------------------------------
create table if not exists sync_state (
  source          text primary key,  -- 'drive', 'slack:#sales', ...
  last_synced_at  timestamptz not null default '2000-01-01'
);

-- ---------------------------------------------------------------------
-- 7b. CONFIG: one row that every workflow reads (n8n node "Config").
--     Edit the values in 2_load_sample_company.sql, not in the workflows.
-- ---------------------------------------------------------------------
create table if not exists brain_config (
  id                     int primary key default 1 check (id = 1),
  drive_folder_id        text,   -- the "AtliQ Company Docs" folder id (from its URL)
  monday_brief_doc_id    text,   -- file id of "leadership__Monday_Brief_Format"
  slack_workspace_url    text,   -- e.g. https://atliq-demo.slack.com
  brain_bot_user_id      text,   -- the bot's member id (starts with U)
  leadership_channel_id  text,   -- #leadership
  alerts_channel_id      text,   -- #brain-alerts
  channels               jsonb not null default '[]'::jsonb  -- [{"channel_id":"C..","channel_name":"sales"}, ...]
);

-- ---------------------------------------------------------------------
-- 8. ATLIQ SALES (from the Codebasics SQL project, summarised)
-- ---------------------------------------------------------------------
create table if not exists dim_customer (
  customer_code int primary key,
  customer      text, platform text, channel text, market text
);
create table if not exists dim_market (
  market text primary key, sub_zone text, region text
);
create table if not exists dim_product (
  product_code text primary key,
  division text, segment text, category text, product text, variant text
);
create table if not exists sales_monthly_summary (
  month                  date not null,
  customer_code          int  not null references dim_customer(customer_code),
  category               text not null,
  sold_quantity          int,
  gross_sales_usd        numeric(14,2),
  net_invoice_sales_usd  numeric(14,2),
  primary key (month, customer_code, category)
);
create table if not exists sales_targets (
  month           date not null,
  region          text not null,
  target_net_usd  numeric(16,2) not null,
  primary key (month, region)
);
create table if not exists marketing_campaigns (
  id             serial primary key,
  campaign       text not null,
  market         text,
  customer_code  int references dim_customer(customer_code),
  category       text,
  channel        text,
  start_date     date,
  end_date       date,
  budget_usd     numeric(12,2),
  status         text,
  notes          text
);

-- One friendly view for the agent: it should query this, not the raw tables.
create or replace view v_sales as
select s.month,
       to_char(s.month, 'Mon YYYY')                                as month_label,
       'Q' || extract(quarter from s.month) || ' ' || extract(year from s.month) as calendar_quarter,
       c.customer, s.customer_code, c.platform, c.channel, c.market, m.region,
       s.category, s.sold_quantity, s.gross_sales_usd, s.net_invoice_sales_usd
from sales_monthly_summary s
join dim_customer c on c.customer_code = s.customer_code
left join dim_market m on m.market = c.market;

-- ---------------------------------------------------------------------
-- 9. SECURITY
--    a) Row level security ON for every table, so only explicit grants
--       allow reads. n8n's admin Postgres credential bypasses RLS
--       (table owner), while brain_reader is subject to RLS policies.
--    b) brain_reader: the ONLY database user the AI agent's SQL tool gets.
--       Read-only, sales tables only, 5 second timeout.
-- ---------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['documents','people','department_owners','unanswered_questions',
    'decisions','eval_questions','eval_runs','sync_state','brain_config','dim_customer','dim_market',
    'dim_product','sales_monthly_summary','sales_targets','marketing_campaigns']
  loop
    execute format('alter table %I enable row level security', t);
  end loop;
end $$;

do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'brain_reader') then
    -- CHANGE THIS PASSWORD before running. Put the same one in n8n.
    create role brain_reader login password 'CHANGE-ME';
  end if;
end $$;

alter role brain_reader set statement_timeout = '5s';
grant usage on schema public to brain_reader;
grant select on dim_customer, dim_market, dim_product,
                sales_monthly_summary, sales_targets, marketing_campaigns, v_sales to brain_reader;

-- RLS applies to brain_reader, so give it read policies on exactly these tables.
do $$
declare t text;
begin
  foreach t in array array['dim_customer','dim_market','dim_product','sales_monthly_summary','sales_targets','marketing_campaigns']
  loop
    execute format('drop policy if exists brain_reader_select on %I', t);
    execute format('create policy brain_reader_select on %I for select to brain_reader using (true)', t);
  end loop;
end $$;

-- Quick self-check (should list 7 objects and nothing else):
-- select table_name from information_schema.role_table_grants where grantee = 'brain_reader';

-- =====================================================================
-- Pending approvals (W4b asks -> W8 Approval intake).
-- The ask's Mattermost post id is the join key: the owner replies in
-- that thread, W8 matches root_id/parent_id here, flips status, then
-- tells W4b to store or drop the fact. brain_reader gets no grant --
-- approvals are not sales data.
-- =====================================================================
create table if not exists pending_approvals (
  id            bigint generated always as identity primary key,
  kind          text        not null default 'teach',   -- teach | decision
  ask_post_id   text        not null unique,            -- post id of the ask in #brain-alerts
  department    text        not null,
  payload       jsonb       not null,                   -- fact + thread context for the reply
  requested_by  text        not null,                   -- Mattermost user id of the asker
  status        text        not null default 'pending', -- pending | approved | rejected
  decided_by    text,
  decided_at    timestamptz,
  created_at    timestamptz not null default now()
);

-- Self-check (should be 0):
-- select count(*) from pending_approvals;

-- =====================================================================
-- Mattermost thread resolution (W8 Approval intake).
-- Mattermost's outgoing-webhook payload carries no root_id/parent_id,
-- so W8 resolves a reply's thread root by joining this foreign table
-- into mattermost.posts (same Postgres instance; the official image
-- trusts localhost, hence the passwordless user mapping). Run this
-- after Mattermost has booted once (it creates its own database).
-- brain_reader gets no grant — this is chat data, not sales data.
-- =====================================================================
create extension if not exists postgres_fdw;

create server if not exists mattermost_local
  foreign data wrapper postgres_fdw
  options (host '127.0.0.1', port '5432', dbname 'mattermost');

create user mapping if not exists for postgres
  server mattermost_local options (user 'postgres');

create foreign table if not exists mm_posts (
  id         varchar(26),
  createat   bigint,
  userid     varchar(26),
  channelid  varchar(26),
  rootid     varchar(26),
  message    text
) server mattermost_local options (table_name 'posts');

-- Self-check (should return the reply's thread root, or 0 rows):
-- select mp.id, mp.rootid from mm_posts mp limit 1;
