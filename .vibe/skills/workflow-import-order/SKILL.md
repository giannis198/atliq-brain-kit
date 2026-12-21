---
name: workflow-import-order
description: Import n8n workflow JSONs in the correct dependency order. Use when setting up the AtliQ Brain Kit workflows — sub-workflows (helpers) must be imported and published before the main workflows that call them.
---

# Workflow Import Order

## Dependency graph

```
W1b (alerts) ◄── errorWorkflow of all others
W1s (store memory) ◄── called by W1, W4a, W4b, W5b, W7
W2s (search memory) ◄── tool of W3
W3 (brain agent) ◄── called by W2, W5, W6b
W4a (ask owner) ◄── called by W2
W4b (teach) ◄── called by W2
W5b (log decision) ◄── tool of W5
```

## Import order (helpers first)

1. **W1b** — alerts (error handler)
2. **W1s** — store in memory (sub-workflow)
3. **W2s** — search memory (sub-workflow)
4. **W3** — brain agent (calls W2s)
5. **W4a** — ask the owner (sub-workflow)
6. **W4b** — teach with approval (sub-workflow)
7. **W5b** — log decision (sub-workflow)
8. **W0** — seed chat history (manual only, keep unpublished)
9. **W1** — learn (Drive + chat ingestion)
10. **W2** — answer in chat (entry point)
11. **W4c** — Friday gap report
12. **W5** — MCP server
13. **W6** — Monday brief
14. **W6b** — nightly accuracy check
15. **W7** — exit interview (optional)

## After import

1. Wire each node to its credential (see n8n-credentials skill)
2. Set timezone to Asia/Kolkata
3. Set Error Workflow = W1b on all workflows
4. Replace placeholder credential IDs in W1s/W2s vector store nodes
5. Publish in order: helpers first, then main workflows
