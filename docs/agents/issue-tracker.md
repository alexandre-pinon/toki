# Issue tracker: Linear

Team **Monboo** (key `BOO`), project **Toki**. Through the Linear MCP (`mcp__linear__*`), team name or id `a2522d3f-e3a8-4578-a3ba-bc44900b5e96`.

- **Statuses**: Backlog, To design, To do, In Progress, In Review, To ship, Done, Canceled, Duplicate. Start a ticket with In Progress, close it with Done.
- **Labels**: `ready-for-agent` marks a spec or ticket an agent can pick up without questions. Bug, Feature, Improvement.
- **Spec and tickets**: a spec is the parent issue, its tickets are sub-issues (`parentId`), ordered by native blocking relations (`blockedBy`).
- **Read a ticket**: `get_issue` with `includeRelations: true` for its blockers. The branch name is its `gitBranchName`, `alex/boo-<NN>-<slug>`.
- **List sub-issues**: `list_issues` with `parentId`. It returns direct children only.
- **Close**: `save_issue` with `state: "Done"`. Merging a PR does not close the ticket.
- **Cancel**: a comment naming the ticket that absorbed it, then `state: "Canceled"`, or `duplicateOf` for a duplicate.
