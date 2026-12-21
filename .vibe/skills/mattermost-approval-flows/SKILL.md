---
name: mattermost-approval-flows
description: Rebuild n8n approval workflows (sendAndWait) for Mattermost using HTTP Request + Webhook pattern. Use when converting Slack approval flows (W4a, W4b, W5b, W7) to Mattermost interactive buttons with outgoing webhook responses.
---

# Mattermost Approval Flows

## Problem

Slack `sendAndWait` has no native Mattermost equivalent. Need to replace with HTTP Request + Webhook.

## Pattern

```
HTTP Request → POST interactive message to Mattermost with buttons
      │
      ▼
Webhook → waits for Mattermost outgoing webhook (button click response)
      │
      ▼
Code → parse response, route to approved/rejected branch
```

## Mattermost interactive message format

```json
{
  "channel_id": "<channel-id>",
  "message": "Approve this?",
  "props": {
    "attachments": [{
      "actions": [
        {"id": "approve", "name": "Approve", "style": "primary"},
        {"id": "reject", "name": "Reject", "style": "danger"}
      ]
    }]
  }
}
```

## Outgoing webhook payload

When user clicks a button, Mattermost sends POST to your webhook URL:
```json
{
  "trigger_id": "...",
  "team_id": "...",
  "channel_id": "...",
  "user_id": "...",
  "post_id": "...",
  "action_id": "approve",
  "action_name": "Approve"
}
```

## Timeout handling

- W4a: 3 days, W4b: 2 days, W5b: 10 minutes, W7: 7 days per question
- Use n8n Wait node or database timestamp check for timeout enforcement
- On timeout: mark as expired, notify requester
