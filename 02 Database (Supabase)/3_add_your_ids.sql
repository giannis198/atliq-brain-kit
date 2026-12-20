-- =====================================================================
-- Your own IDs. Run AFTER 1_create_tables.sql, the CSV
-- import and 2_load_sample_company.sql. Replace every YOUR_... value (keep the quotes).
-- Where to find each ID: START HERE - Complete Setup Guide.html, step 6.
-- =====================================================================

update brain_config set
  drive_folder_id       = 'YOUR_DRIVE_FOLDER_ID',
  monday_brief_doc_id   = 'YOUR_MONDAY_BRIEF_DOC_ID',
  slack_workspace_url   = 'https://YOUR-WORKSPACE.slack.com',
  brain_bot_user_id     = 'YOUR_BOT_MEMBER_ID',
  leadership_channel_id = 'YOUR_LEADERSHIP_CHANNEL_ID',
  alerts_channel_id     = 'YOUR_BRAIN_ALERTS_CHANNEL_ID',
  channels = '[{"channel_id":"YOUR_SALES_ID","channel_name":"sales"},
               {"channel_id":"YOUR_MARKETING_ID","channel_name":"marketing"},
               {"channel_id":"YOUR_FINANCE_ID","channel_name":"finance"},
               {"channel_id":"YOUR_LEADERSHIP_CHANNEL_ID","channel_name":"leadership"}]'
where id = 1;

-- Your own Slack account becomes the COO of the sample company (sees everything)
update people set slack_user_id = 'YOUR_MEMBER_ID' where role = 'leadership' and title = 'COO';

-- Optional: a second Slack account as the intern (sees the least), to test access
-- update people set slack_user_id = 'YOUR_SECOND_ACCOUNT_MEMBER_ID' where role = 'intern';

-- For testing, you answer for every department (all owner questions come to you)
update department_owners set owner_slack_id = 'YOUR_MEMBER_ID';

select * from brain_config;
