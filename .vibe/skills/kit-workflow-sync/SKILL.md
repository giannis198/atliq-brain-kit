---
name: kit-workflow-sync
description: Sync live n8n workflows back into the kit's JSON files under "05 n8n workflows (import these)" with credentials scrubbed to REPLACE_WITH placeholders. Use after editing live workflows, when adding a new workflow to the kit, before committing workflow changes, or when asked to "kit sync", "export workflows", or scrub credentials.
---

# Kit Workflow Sync

## Export

```bash
N8N=01setupdockercaddycloudflare-n8n-1
docker exec $N8N n8n export:workflow --id=<workflow-id> --pretty --output=/tmp/wf.json
docker cp $N8N:/tmp/wf.json /tmp/opencode/wf.json
```

- `--output` writes clean JSON (a top-level array). Redirecting stdout instead prepends an n8n banner line ("Error tracking disabled…") — strip it if present.
- Export only the kit's workflows — never the TEST workflows.

## Scrub (single python pass)

- Every node `credentials[t].id` → `REPLACE_WITH_<TYPE>_CREDENTIAL_ID`, mapped by credential **type**: `postgres` → POSTGRES, `mattermostApi` → MATTERMOST, `openRouterApi` → OPENROUTER. **Raise on unknown types** — never write an unscrubbed id through.
- Set `active: false`.
- KEEP the workflow `id` and any `workflowId.value` references to other kit workflows — kit convention is that sub-workflow refs carry live ids.
- Keep everything else the export includes (staticData, pinData, versionMetadata…) — kit files import fine with them.

## Write and verify

- Overwrite `05 n8n workflows (import these)/<existing-name>.json` (match the current filename exactly).
- Assert: every `credentials` block contains only `REPLACE_WITH_*` ids, `active` is false, node count matches live.
- If the call graph changed: check `workflow-import-order` skill. If wiring/counts changed: update MANUAL.md ("Workflows to import", known issues, architecture diagram).
