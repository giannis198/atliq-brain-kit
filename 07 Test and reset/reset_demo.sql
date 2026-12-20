-- Run before each recording take, so every demo starts clean.
-- Keeps: Drive docs and Slack history in memory, sales data, people, config.
-- Removes: everything the demo itself adds (owner answers, taught facts,
-- logged decisions, exit notes, unanswered questions, test runs).

delete from documents
where metadata->>'source' in ('owner_answer', 'teach', 'decision', 'exit_interview');

truncate unanswered_questions restart identity;
truncate decisions restart identity;
delete from eval_runs where run_at > now() - interval '1 day';

-- Check: should be 0
select count(*) as demo_leftovers from documents
where metadata->>'source' in ('owner_answer', 'teach', 'decision', 'exit_interview');

-- FULL RESET (only if memory looks wrong): uncomment, then run W1 "Run now".
-- truncate documents restart identity;
-- update sync_state set last_synced_at = '2000-01-01';
