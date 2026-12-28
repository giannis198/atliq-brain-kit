---
name: mattermost-approval-flows
description: Owner-approval flows for AtliQ Brain asks — W4b saves a pending_approvals row keyed by the ask's Mattermost post id, the owner replies approve/reject in the thread, and W8 Approval intake matches the reply and calls W4b back. Use when building or debugging teach/decision approvals, changing approve or reject wording, extending reply intake to W5b/W7/W4a, or tracing why an approval reply did nothing.
---

# Mattermost Approval Flows (built: text replies, not buttons)

## Flow (teach path, live)

```
W2 "remember …" → W4b
  ├─ LLM classifies department → Find owner (department_owners)
  ├─ Tell the asker (threaded reply)
  ├─ Ask owner: @mention in #brain-alerts, last line
  │     _Reply in this thread with *approve* or *reject*._
  └─ Remember ask → Save pending → pending_approvals
        (kind='teach', ask_post_id = ask's Mattermost post id, status='pending')

owner replies in that thread
  → Mattermost outgoing webhook #2 (#brain-alerts, no trigger words)
  → W8: Parse reply → Find pending → Is owner? → Approve? / Reject?
  → update … where status='pending'   (0 rows = silent stop; dup replies no-op)
  → executeWorkflow → W4b(action=approve|reject)
       approve: Config → Approved? → Make memory → Store in memory (W1s) → Done
       reject:              Rejected? → Not approved
       no action:           falls through to the department-classification ask chain
```

## Facts that bite

- The outgoing-webhook payload has **no `root_id`/`parent_id`** — only `token, team_id, channel_id, user_id, user_name, post_id, text, trigger_word, timestamp`. W8 resolves the thread root by joining `mm_posts`, a postgres_fdw foreign table in `atliq_brain` over `mattermost.posts`: `ask_post_id = coalesce(nullif(mp.rootid,''), mp.id)`.
- Only `department_owners.owner_slack_id` may decide (`Is owner?`); anyone else gets "Only \<First\> can respond to this ask." with status unchanged. The ask text shows `owner_name`, which can differ from the mentioned user.
- The bot excludes itself via `brain_config.brain_bot_user_id` — this must be the real Mattermost user id; a stale id makes the bot's own ask match itself and reply a refusal.
- Decision regexes: `/^approve\b/i`, `/^reject\b/i`. Any other reply inside an ask thread gets "Please reply *approve* or *reject*…". Replies in other threads match nothing and stop silently.
- Duplicate or late replies: the `status='pending'` guard makes the update hit 0 rows → execution stops, no second store.
- W4b runs its ask chain whenever `action` is absent, so W2's original call needs no changes.

## Still open

- Timeouts/expiry (W4a 3d, W4b 2d, W5b 10m, W7 7d): not implemented — stale `pending` rows persist; add a scheduled sweep if needed.
- W4a owner-ask answers, W5b decisions, W7 exit-interview saves: asks post to #brain-alerts but insert no `pending_approvals` row, and W8 only routes `action` to W4b. Extend by inserting rows (with `kind`) and adding a matching W8 branch.
- Button-based approvals (`props.attachments` actions) remain an unimplemented alternative.
