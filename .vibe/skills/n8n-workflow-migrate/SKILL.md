---
name: n8n-workflow-migrate
description: Migrate n8n workflow JSON files between chat platforms (Slack→Mattermost) or LLM providers. Use when converting n8n-nodes-base.slack/slackTrigger nodes to mattermost equivalents, replacing slack.com/api/* HTTP calls with Mattermost /api/v4/*, swapping LLM model names/credentials to generic placeholders, or renaming credentials across all workflow files. Handles bulk JSON edits safely with validation.
---

# n8n Workflow Migration

## Node type mapping (Slack → Mattermost)

| Slack                         | Mattermost                                        |
| ----------------------------- | ------------------------------------------------- |
| `n8n-nodes-base.slack`        | `n8n-nodes-base.mattermost`                       |
| `n8n-nodes-base.slackTrigger` | Mattermost trigger (community package or webhook) |

## API endpoint mapping

| Slack                                         | Mattermost                        |
| --------------------------------------------- | --------------------------------- |
| `https://slack.com/api/chat.postMessage`      | `POST /api/v4/posts`              |
| `https://slack.com/api/conversations.history` | `GET /api/v4/channels/{id}/posts` |
| `https://slack.com/api/conversations.replies` | `GET /api/v4/posts/{id}`          |

Auth: `Authorization: Bearer <xoxb-token>` → `Authorization: Bearer <mattermost-token>`

## LLM generic-ification

- Model value `claude-sonnet-5` → `REPLACE_WITH_YOUR_MODEL`
- Credential name `Anthropic (Claude)` → `LLM API`
- Node name `Anthropic Chat Model` → `LLM Chat Model`
- Update connections that reference renamed nodes

## Process

1. Read all `*.json` in the workflows folder
2. For each node, apply the mapping table to `type`, `credentials`, `parameters`
3. For HTTP Request nodes, replace Slack API URLs with Mattermost equivalents
4. For sendAndWait operations, flag them — they need HTTP Request + Webhook rebuild (not a simple swap)
5. Write back with `json.dump(indent=2, ensure_ascii=False)`
6. Validate: reload every file, confirm valid JSON
7. Grep for remaining references to the old platform

## Credential renaming (bulk)

```python
import json, glob
for f in glob.glob('*.json'):
    data = json.load(open(f))
    for node in data.get('nodes', []):
        for key, cred in node.get('credentials', {}).items():
            if isinstance(cred, dict) and cred.get('name') == 'OLD_NAME':
                cred['name'] = 'NEW_NAME'
    json.dump(data, open(f, 'w'), indent=2, ensure_ascii=False)
```

## sendAndWait replacement pattern

Slack `sendAndWait` has no native Mattermost equivalent. Replace with:

1. HTTP Request node → POST interactive message to Mattermost with buttons
2. Webhook node → wait for Mattermost outgoing webhook response
3. Code node → parse response, route to approved/rejected branch
