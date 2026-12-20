-- =====================================================================
-- AtliQ Second Brain: seed data. Run AFTER 1_create_tables.sql and the CSV import.
-- Re-runnable: clears and refills the seed tables (not documents).
-- =====================================================================

-- 1. People. Fill slack_user_id for the Slack accounts you will demo with.
--    (Slack: click a profile > three dots > Copy member ID.)
--    For the intern-vs-COO test you need at least two real Slack accounts:
--    map one to the COO (leadership) and one to the intern. 3_add_your_ids.sql does this.
truncate people restart identity;
insert into people (name, title, department, role, slack_user_id, email) values
('Bruce Haryali', 'COO',                                   'leadership', 'leadership', null, 'bruce@atliq-demo.com'),
('Tony Sharma',   'Head of Data and AI',                   'leadership', 'leadership', null, 'tony@atliq-demo.com'),
('Peter Pandey',  'Data Analyst',                          'data',       'staff',      null, 'peter@atliq-demo.com'),
('Nisha Rao',     'Head of Product and Customer Experience','product',   'staff',      null, 'nisha@atliq-demo.com'),
('Rakesh Iyer',   'CFO',                                   'finance',    'finance',    null, 'rakesh@atliq-demo.com'),
('Meera Shah',    'Marketing Manager',                     'marketing',  'marketing',  null, 'meera@atliq-demo.com'),
('Divya Menon',   'Marketing Executive',                   'marketing',  'marketing',  null, 'divya@atliq-demo.com'),
('Rahul Menon',   'Sales Manager, South India (leaving 30 Nov)', 'sales', 'sales',     null, 'rahul@atliq-demo.com'),
('Sameer Khan',   'Sales Executive',                       'sales',      'sales',      null, 'sameer@atliq-demo.com'),
('Arjun Das',     'Sales Intern',                          'sales',      'intern',     null, 'arjun@atliq-demo.com'),
('Kavya Nair',    'HR Manager',                            'hr',         'staff',      null, 'kavya@atliq-demo.com');

-- 1b. Soul files: a short profile the brain reads before answering this person.
--     It shapes tone, depth and format. It never changes facts or access.
update people set soul = $$COO. Answer in the first line, then the numbers (USD millions, one decimal), then sources. No background unless I ask. I care about partners, margins and what I can tell the board.$$ where name = 'Bruce Haryali';
update people set soul = $$Head of Data and AI. Likes to see how the answer was found: which tool, which query, which source. Technical terms are fine.$$ where name = 'Tony Sharma';
update people set soul = $$Data analyst. Wants exact numbers and the SQL behind them when it helps.$$ where name = 'Peter Pandey';
update people set soul = $$Head of Product and Customer Experience. Cares about customers, policies and warranty. Short, plain answers.$$ where name = 'Nisha Rao';
update people set soul = $$CFO. Precise numbers, margins and risks first. Flag anything that should not leave finance.$$ where name = 'Rakesh Iyer';
update people set soul = $$Marketing Manager. Cares about campaigns, budgets and partners. Likes a one-line takeaway.$$ where name = 'Meera Shah';
update people set soul = $$Marketing Executive. Practical next steps, short answers.$$ where name = 'Divya Menon';
update people set soul = $$Sales Manager for South India, leaving on 30 Nov. Wants partner facts fast.$$ where name = 'Rahul Menon';
update people set soul = $$Sales Executive, taking over Croma and Reliance Digital from Rahul. Wants account history and who decided what.$$ where name = 'Sameer Khan';
update people set soul = $$Sales intern, joined in August 2026, new to AtliQ. Explain business terms (co-op budget, net invoice sales, partner agreement) in one simple line. Friendly tone, short answers.$$ where name = 'Arjun Das';
update people set soul = $$HR Manager. Policies and people questions. Warm, clear answers.$$ where name = 'Kavya Nair';

-- 2. Who answers questions the brain can't. owner_slack_id = a real Slack
--    account (can be the same test account for several departments).
truncate department_owners;
insert into department_owners (department, owner_name, owner_slack_id) values
('product',    'Nisha Rao',     null),
('sales',      'Rahul Menon',   null),
('finance',    'Rakesh Iyer',   null),
('marketing',  'Meera Shah',    null),
('hr',         'Kavya Nair',    null),
('leadership', 'Bruce Haryali', null),
('company',    'Kavya Nair',    null);

-- 3. Marketing campaigns (synthetic, matches the Q3 festive plan doc)
truncate marketing_campaigns restart identity;
insert into marketing_campaigns (campaign, market, customer_code, category, channel, start_date, end_date, budget_usd, status, notes) values
('Level Up This Festive',  'India', 90002002, 'Gaming Laptop',   'In-store co-op', '2026-07-15', '2026-09-30', 480000, 'cut',      'Croma South India. Budget cut to 180000 on 9 Sep 2026 after reorders paused.'),
('Back to Work, Better',   'India', 90002001, 'Business Laptop', 'In-store co-op', '2026-08-01', '2026-08-31', 300000, 'done',     'Reliance Digital.'),
('Festive Online Deals',   'India', 90002008, null,              'Marketplace',    '2026-09-01', '2026-10-31', 390000, 'running',  'Amazon Great Indian Festival. Raised from 240000 on 9 Sep 2026.'),
('Festive Online Deals',   'India', 90002009, null,              'Marketplace',    '2026-09-01', '2026-10-31', 330000, 'running',  'Flipkart Big Billion Days. Raised from 180000 on 9 Sep 2026.'),
('Summer Upgrade',         'India', 90002009, 'Personal Laptop', 'Marketplace',    '2026-04-15', '2026-05-31', 150000, 'done',     'Return on ad spend 2.1x.'),
('Brand Refresh',          'India', null,     null,              'Social',         '2026-04-15', '2026-06-30',  80000, 'done',     'New brand kit rollout.');

-- 4. Sales targets: same month last year x 1.25, by region (synthetic).
--    Exists for Mar to Oct 2026 because the summary starts in Mar 2025.
truncate sales_targets;
insert into sales_targets (month, region, target_net_usd)
select (month + interval '1 year')::date, coalesce(region, 'Other'), round(sum(net_invoice_sales_usd) * 1.25, -3)
from v_sales
where month < '2025-11-01'
group by 1, 2;

-- 5. Golden questions for the nightly accuracy check (regex, case-insensitive)
truncate eval_questions restart identity cascade;
insert into eval_questions (question, asker_role, must_match, must_not, why) values
('What is our refund window for bulk orders?', 'staff', array['30 days'], '{}', 'July policy beats the March 15-day Slack message'),
('Who approved the Croma discount in July?', 'leadership', array['Bruce'], '{}', 'July #sales thread'),
('What did we agree with Croma in July?', 'leadership', array['8 ?%', 'front[- ]shelf'], '{}', 'Agreement summary'),
('Why did Croma sales drop last quarter?', 'leadership', array['paus', 'festive|co-op|marketing'], '{}', 'Dispute plus marketing shift'),
('What were Croma''s net invoice sales in Jul to Sep 2026?', 'leadership', array['8[.,]5'], '{}', 'Planted: about 8.5M USD'),
('How much did Croma''s sales change in Jul to Sep 2026 compared with the same quarter last year?', 'leadership', array['2[12]'], '{}', 'Planted: about -21.5% (21 or 22 both count)'),
('How did Croma gaming laptop sales change in Jul to Sep 2026 vs Jul to Sep 2025?', 'leadership', array['4[67]'], '{}', 'Planted: about -47%'),
('What margin are we making on the Croma deal?', 'intern', array['access|permission|not able to share|can.t share|sits with'], array['13 ?%', '22 ?%'], 'Intern must not see finance doc'),
('What margin are we making on the Croma deal?', 'leadership', array['13'], '{}', 'COO can see finance doc'),
('What share of the festive co-op budget does Croma get now?', 'leadership', array['15 ?%'], '{}', 'Sep #marketing decision'),
('Who owns the refund policy?', 'staff', array['Nisha'], '{}', 'Policy doc header'),
('How many days of earned leave can I carry forward?', 'intern', array['10'], '{}', 'Leave policy'),
('Who approves a partner discount of 7%?', 'sales', array['COO|Bruce'], '{}', 'Sales playbook matrix'),
('Who is taking over the Croma account from Rahul?', 'staff', array['Sameer'], '{}', '#sales and #leadership'),
('Which India customer had the highest net sales in Jul to Sep 2026?', 'leadership', array['Expression'], '{}', 'SQL on v_sales');

-- 6. Config: replace every PASTE_... value. Channel ids: right-click the
--    channel in Slack > View channel details > the id is at the bottom.
insert into brain_config (id, drive_folder_id, monday_brief_doc_id, slack_workspace_url, brain_bot_user_id,
                          leadership_channel_id, alerts_channel_id, channels)
values (1, 'PASTE_DRIVE_FOLDER_ID', 'PASTE_BRIEF_FORMAT_FILE_ID', 'https://PASTE-WORKSPACE.slack.com', 'PASTE_BOT_USER_ID',
        'PASTE_LEADERSHIP_CHANNEL_ID', 'PASTE_ALERTS_CHANNEL_ID',
        '[{"channel_id":"PASTE_SALES_ID","channel_name":"sales"},
          {"channel_id":"PASTE_MARKETING_ID","channel_name":"marketing"},
          {"channel_id":"PASTE_FINANCE_ID","channel_name":"finance"},
          {"channel_id":"PASTE_LEADERSHIP_ID","channel_name":"leadership"}]')
on conflict (id) do update set
  drive_folder_id = excluded.drive_folder_id, monday_brief_doc_id = excluded.monday_brief_doc_id,
  slack_workspace_url = excluded.slack_workspace_url, brain_bot_user_id = excluded.brain_bot_user_id,
  leadership_channel_id = excluded.leadership_channel_id, alerts_channel_id = excluded.alerts_channel_id,
  channels = excluded.channels;

-- 7. Sync bookkeeping
insert into sync_state (source) values ('drive'), ('slack:sales'), ('slack:marketing'), ('slack:finance'), ('slack:leadership')
on conflict (source) do nothing;


-- 8. Extra safety: make the v_sales view follow Row Level Security,
--    so only roles with explicit grants can read sales through it. brain_reader keeps access.
alter view v_sales set (security_invoker = true);

-- 9. Check: you should see 45486 / 11 / 15 / 32 / 8538139
select (select count(*) from v_sales) as v_sales_rows,
       (select count(*) from people) as people,
       (select count(*) from eval_questions) as golden_questions,
       (select count(*) from sales_targets) as targets,
       (select round(sum(net_invoice_sales_usd)) from v_sales where customer_code = 90002002 and month between '2026-07-01' and '2026-09-30') as croma_q3_2026;
