---
name: n8n-mcp-workflow-edit
description: Edit live n8n workflows through the n8n-mcp tools (validate → atomic update → publish) and create new workflows with the Workflow SDK. Use when changing a running workflow's nodes or connections, adding nodes or groups, creating a workflow from code, debugging why an edit didn't take effect in executions, or hitting n8n-mcp errors (HTTP 423, TOP_LEVEL_ITEMS_OVER_CEILING, SDK parse errors).
---

# n8n-mcp Workflow Edit

## Edit loop (existing workflows)

1. `get_workflow_details(detailLevel: "full")` — read current nodes, connections, groups.
2. Validate every changed/new node config first: `validate_node_config({ nodes: [...] })` (batch).
3. Apply everything in ONE `update_workflow` call — operations are atomic (max 100; if one fails, nothing saves).
4. Verify: re-read details, or check an execution's `runData` node list via `get_workflow_execution(includeData)`.

## Gotchas

- **Draft vs active version**: edits land on the draft, but `executeWorkflow` sub-calls run the **active** version. After editing a sub-workflow (W1s, W3, W4a, W4b, W8…), call `publish_workflow` — otherwise executions silently run the old graph. Symptom: `get_workflow_details` shows the new nodes, yet the execution's `runData` never mentions them.
- HTTP 423 `Cannot modify workflow while it is being edited` — the workflow is open in the n8n editor. Ask the user to close it, then retry.
- `setNodeParameter` nests `parameters` wrongly — use `updateNodeParameters` with `replace: true`.
- IF/ai edges need explicit `sourceIndex` (`targetIndex` too where the schema asks): output 0 = true, output 1 = false.
- `addNodeGroup` requires the node set to be ONE connected subgraph with a single entry and a single exit — a router whose successors point outside the group is rejected. `TOP_LEVEL_ITEMS_OVER_CEILING` = group more stages; `[pre-existing]` warnings are not yours to fix.
- Node-group operations are the only non-atomic ones (skipped and reported in `skippedOperations`).

## New workflows (Workflow SDK)

1. Read `get_workflow_sdk_reference` (sections `guidelines`, `design`) first — the SDK is a restricted TS subset, not arbitrary JS.
2. `validate_workflow({ code })` — iterate until `valid: true`.
3. `create_workflow_from_code({ code, description })` — returns the workflowId; credentials bind by name via `newCredential('Postgres (admin)')` and auto-assign.
4. `publish_workflow` — required before webhooks or sub-workflow calls work against it.

SDK rules that bite:

- No arrow functions, no function declarations, no native array/string methods (`.map`, `.join`…) in builder code — inline literals, or generate repetitive text in the calling script and interpolate it into the code string.
- `jsCode` strings: build them with `String.raw` in the calling script so `\n` stays escaped. A normal template literal turns them into real newlines → SDK parse fails with `Unterminated string constant`.
- Shape: `import { workflow, node, trigger, sticky, ifElse, newCredential } from '@n8n/workflow-sdk';` … `export default workflow(id, name).add(trigger).to(a.to(b))`, branching with `ifElse(...).onTrue(x).onFalse(y)`.
