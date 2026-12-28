---
name: n8n-credentials
description: Create and name n8n credentials correctly for the AtliQ Brain Kit workflows. Use when setting up Postgres credentials, LLM API credentials, Mattermost bot tokens, Google Drive OAuth, Gemini embeddings, or Tavily web search credentials in n8n.
---

# n8n Credentials

## Required credentials (exact names)

| Name                                | Type                | Connection details                                                    |
| ----------------------------------- | ------------------- | --------------------------------------------------------------------- |
| `Postgres (admin)`                  | Postgres            | host=`postgres`, port=5432, user/password from .env, db=`atliq_brain` |
| `Postgres brain_reader (read-only)` | Postgres            | same host, user=`brain_reader`, password from setup                   |
| `LLM API`                           | LLM provider        | your provider (OpenAI/Anthropic/OpenCode/etc.), model in node         |
| `Mattermost`                        | Mattermost          | server=`http://mattermost:8065`, token from bot account               |
| `Google Drive (AtliQ)`              | Google Drive OAuth2 | OAuth client from Google Cloud Console                                |
| `Google Gemini API`                 | Google Palm         | API key from Google AI Studio                                         |
| `Tavily API key`                    | Header Auth         | `Authorization: Bearer tvly-...`                                      |

## Credential naming rules

- Names must match EXACTLY what the workflows expect
- Placeholder IDs in workflow JSONs: replace with actual credential IDs after creation
- Never reuse names across different credential types

## Testing credentials

After creating each, click "Test connection" in n8n. All should show green.
