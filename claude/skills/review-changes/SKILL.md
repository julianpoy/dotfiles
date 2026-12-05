---
name: review-changes
description: "Multi-agent review of staged or unstaged git changes, the current branch, or the last N commits, for bugs, functionality, related code outside the diff that must change too, the approach and its assumptions, best practices, repo practice adherence, and style and naming adherence. Can apply the verified fixes."
when_to_use: "Use when the user asks to spin up or launch a number of agents to review the staged or unstaged changes, the current branch, or the last few commits, for example \"Please spin up 3 agents and review the staged changes. Apply the changes you feel relevant.\" or \"Spin up 4 agents and review the last 2 commits.\""
argument-hint: "[agent-count] [staged|unstaged|branch|HEAD~N] [apply]"
allowed-tools: Bash(git diff *) Bash(git status *) Bash(git ls-files *) Bash(git log *) Bash(git rev-parse *) Bash(git symbolic-ref *) Bash(gh pr view *)
---

# Review changes

Reviewer agents with fresh context read the diff, each one for its assigned areas. You verify what they find, and apply the fixes if the user asks for it.

## Current state

Staged:
!`git diff --cached --stat`

Unstaged:
!`git diff --stat`

Untracked:
!`git ls-files --others --exclude-standard`

## Step 1: Read the request

Arguments: $ARGUMENTS

Get these values from the arguments or from the user's message:

- `AGENT_COUNT`: the number of agents. If there is no number, use 3.
- `SCOPE`: `staged`, `unstaged`, `branch`, or `HEAD~N`. "The last N commits" means `HEAD~N`. If there is none of these, use `both` and say so in the report.
- `APPLY`: true only when the user tells you to apply changes. Otherwise false.

| Scope | Diff command | Commit range | Also in scope |
|---|---|---|---|
| staged | `git diff --cached` | None | Nothing |
| unstaged | `git diff` | None | All untracked files, read in full. Skip binary files. |
| both | `git diff HEAD` | None | All untracked files, read in full. Skip binary files. |
| branch | `git diff {base}...HEAD` | `{base}..HEAD` | Nothing |
| HEAD~N | `git diff HEAD~N HEAD` | `HEAD~N..HEAD` | Nothing |

For the branch scope, find `{base}`:

1. Run `gh pr view --json baseRefName,title,body`. If it returns a PR, use the first of `origin/{baseRefName}` and `{baseRefName}` that `git rev-parse --verify` finds. Keep the title and body for Step 2.
2. If there is no PR, or `gh` fails, run `git symbolic-ref --short refs/remotes/origin/HEAD`.
3. If that fails, use the first of `main` and `master` that `git rev-parse --verify` finds.
4. If you still have no base, ask the user for the base branch.

For the HEAD~N scope, run `git rev-parse --verify HEAD~N`. If it fails, the repo has too few commits, so stop here and tell the user.

For the branch and HEAD~N scopes, run `git log --oneline {commit range}` to get the commit list. "Current state" shows only uncommitted changes, which are not in these scopes. If it shows uncommitted changes, say in the report that the review does not include them. Record each file that is in the diff and also has uncommitted changes.

Done when all three values are set and the scope has changes. For the staged, unstaged, and both scopes, use "Current state". For the branch and HEAD~N scopes, use the commit list. If the scope has no changes, stop here and tell the user, before you launch any agent.

## Step 2: Write the requirements

Write the requirements of the change as two numbered lists. Number the user requirements U1, U2, and so on. Number the agent requirements A1, A2, and so on.

User requirements are what the user wrote in their own words. Use these sources:

1. A spec, issue, or file that the user gave.
2. The user's own messages in this conversation.

Agent requirements are what the coding agent added during the work. Use these sources:

1. Plans that the agent wrote, also when the user approved them. Approval of a plan does not make each item in it a user requirement.
2. For the branch scope, the title and body of the PR from Step 1.
3. For the branch and HEAD~N scopes, the commit messages. Get them with `git log --format=%B {commit range}`.
4. Each other source that the user did not write. If you cannot tell who wrote a source, put its items in this list.

State what the change must do. Leave out how you built it, the trade-offs you chose, and why the code looks the way it does. The reviewers must judge the code without your reasoning.

If a list has no source, write "None available." for it. Requirements that you infer from the diff are not requirements.

Done when each item is a requirement from a source of its list, or the list says "None available."

## Step 3: Assign areas to agents

The areas are in "Review areas" below. They are in three groups:

- Code group: Bugs, Best practices, Style. Each code reviewer gets all three areas. The code reviewers do the same review independently.
- Other group: Functionality, Related code, Repo practice. The other reviewers split these areas.
- Approach: one agent, the skeptic, gets only this area. When there are 2 or more agents, the skeptic never shares its agent with another area.

Use this table exactly.

| Agents | Code reviewers | Other reviewers | Skeptic |
|---|---|---|---|
| 1 | One agent does all seven areas | | |
| 2 | One agent does the code group and the other group | | 1 |
| 3 | 1 | A: Functionality, Related code, Repo practice | 1 |
| 4 | 2 | A: Functionality, Related code, Repo practice | 1 |
| 5 | 2 | A: Functionality. B: Related code, Repo practice | 1 |
| 6 | 3 | A: Functionality. B: Related code, Repo practice | 1 |
| 7+ | Agents minus 4 | A: Functionality. B: Related code. C: Repo practice | 1 |

The diff is large when it has more than 15 changed files or more than 1000 changed lines. Use the last line of `{diff command} --stat`, and add each untracked file in scope with its line count.

Put the changed files in file groups for the code reviewers:

- Small diff, or fewer than 4 code reviewers: one group with all changed files.
- Large diff with 4 or more code reviewers: divide the number of code reviewers by 2 and round down. Make that number of groups. Put files of the same feature or directory in the same group, and give the groups about the same number of changed lines. Assign the code reviewers to the groups in turn, so that each group gets at least 2 code reviewers.

Give each code reviewer the files of its group in a different order. Rotate the list so that each reviewer starts at a different file.

In each file group, give the code reviewers start methods 1, 2, and 3 in turn, then start again at 1. The start methods are in Step 4.

## Step 4: Launch the agents

Launch all agents in one message so they run in parallel. Use `subagent_type: "general-purpose"`, because it loads CLAUDE.md (Explore and Plan do not).

Fill in each placeholder in this template. Copy the full text of each assigned area from "Review areas", with its smells.

Use one of these for `{team line}`:
- The only agent: "No other agents review this change."
- A code reviewer when there are other code reviewers: "{number of other code reviewers} other reviewers review the same areas independently. Report each finding that you have evidence for. Do not leave a finding out because another reviewer can find it."
- All other agents: "Other agents review the other areas."

Use one of these for `{file line}`:
- A code reviewer when there is one file group: "Read the changed files in this order: {file list}."
- A code reviewer when there is more than one file group: "Your files, in this order: {file list}. Read these files in full and trace their callers. Use the rest of the diff only for context. Report findings only in your files and in code that your files affect."
- All other agents: "Review all changed files."

Use one of these for `{start line}`:
- A code reviewer with start method 1: "Start with the diff, and read it from top to bottom."
- A code reviewer with start method 2: "Start at the code that calls the changed code, such as routes, handlers, and public functions. Follow the data into the change."
- A code reviewer with start method 3: "Start at the edges of the changed code: bad input, error paths, empty values, and concurrent calls."
- All other agents: remove this line.

Use one of these for `{disk line}`:
- Branch or HEAD~N scope, when files in the diff have uncommitted changes: "These files have uncommitted changes that are not in scope: {file list}. Read each of them with `git show HEAD:` and the file path, not from disk."
- All other cases: remove this line.

```
You are one of {AGENT_COUNT} reviewers of code changes in {repo path}. Review only for the areas below. {team line}

Do the review yourself. Do not start the review-changes skill or any other review skill, and do not launch agents.

The user wrote the user requirements. The coding agent added the agent requirements, and the user did not check each one.

User requirements:
{numbered user requirements, or "None available."}

Agent requirements:
{numbered agent requirements, or "None available."}

Changes to review:
- Run `{diff command}` to get the diff.
- {list of untracked files, or "No untracked files are in scope."}
- {file line}
- {start line}
- {disk line}

Your areas:
{area text}

Rules:
- You are read-only. Use only commands that read: file reads, searches, `git diff`, `git log`, `git show`, `git blame`, and web searches. Leave files, the git index, databases, and containers as they are.
- Read the full changed files, not only the diff hunks. Read callers, callees, and similar existing code to confirm each finding.
- Report problems in the changed code, problems that the change causes in other code, and code outside the diff that must change with it.
- Each finding needs evidence: a concrete failure scenario, a rule and the file it is written in, a requirement number, a named smell, existing code that the change differs from, or, for Approach, the hole in the current approach and the existing code or docs that show it. A finding with no evidence is not a finding.
- CLAUDE.md and documented repo standards override the smells. If the repo accepts a pattern, the smell does not apply.
- Skip what the linter, formatter, or type checker already catches.
- A documented rule that the code breaks is a violation. A smell or a preference is a judgement call.
- If you find nothing, return "No findings."

Return only this list, most severe first. Keep each finding under 80 words, or under 150 words for an Approach finding, not counting the quoted code:

### {n}. {short title}
- Area: {area}
- Kind: violation | judgement call
- Severity: high | medium | low
- Location: {file_path:line}
- Code: {the quoted lines}
- Problem: {what is wrong}
- Evidence: {see the rules above}
- Fix: {the specific change}

If "Related code" is one of your areas, add the coverage table from that area after the findings. Return the table also when you have no findings.
```

Done when every agent has returned.

## Step 5: Verify and merge

1. Merge duplicate findings. Record each area that found each one. For a code group finding, also record how many code reviewers found it, for example "found by 2 of 3". Count only the code reviewers that had the file of the finding. A finding that only one reviewer found stays in. The count does not replace step 2.
2. Open the cited code for each finding and confirm that the problem is real at that location. Agent findings are claims, not facts. Remove each finding that you cannot confirm. For each file that you recorded in Step 1 with uncommitted changes, open it with `git show HEAD:` and the file path, not from disk.
3. If you wrote this code, you are biased toward it. A finding is still valid when the code does what you meant it to do. Skip a finding for a deliberate choice only when the user agreed to that choice in this conversation, and say where. Approval of a plan that you wrote is not agreement to each choice in it. An earlier review in this conversation does not decide a verdict. The user often does not read Skip findings, so a Skip that the user did not apply is not a rejection. Judge each finding again from the start, and do not copy its earlier verdict. Only a user message that rejects the finding dismisses it.
4. If two findings conflict, choose one and give the reason.
5. For each Approach finding, confirm that the hole is real, that the alternative closes it, and that the alternative meets each user requirement that it does not propose to change.
6. Check the "Related code" coverage table. Open each peer with the status "missed", and each peer with the status "not needed" that has a weak reason or no reason. If a "not needed" reason is wrong, change the row to "missed" and add a finding. If a peer that you know about is not in the table, add it. The table is for your check only. Do not put it in the report. A missed peer becomes a normal finding, so nothing from the table is lost.
7. Give each finding a verdict:
   - **Apply**: a real bug, a missing or wrong requirement, a violation of a documented rule, a mismatch with nearby code style, an unclear name as described in "Style adherence", a related code peer that must get the same change, code that the change made unused, a simplification with the same behavior, or an Approach finding where the hole is real and the alternative closes it at a cost that the hole justifies.
   - **Skip**: a judgement call that nearby code does not support, a speculative risk, work outside the requirements (a missed related code peer is not outside them), a fix that costs more than the problem, or an Approach alternative that only moves the cost to a different place.
   - **Ask**: a fix that CLAUDE.md says needs the user's confirmation, or a fix that needs a product decision.

   A large Approach alternative is not a reason to skip it by itself. Compare the cost with the hole.

Done when each finding has a verdict and a one-line reason.

## Step 6: Report, and apply if APPLY is true

If APPLY is false, leave all files as they are.

If APPLY is true:

1. Apply each finding with the verdict Apply. Find the code by the quoted lines in the finding, not by the line number. Follow CLAUDE.md and match nearby code.
2. Leave your edits unstaged, and do not commit or amend. For the staged scope, this keeps your edits separate from the user's staged work. For the branch and HEAD~N scopes, this keeps the user's commits as they are.
3. Run the verification commands in CLAUDE.md. Fix failures that your edits caused. Report failures that were there before your edits.
4. Review once. The user decides if another review is necessary. Each pass finds new judgement calls, so repeated passes do not reach a clean result.

Report the findings grouped by area, in the order of "Review areas", so a clean area does not hide a failing one. Do not write the heading/body for an area that has 0 findings (Ask findings do not count towards this number, since they are present in the Ask section instead). Number the findings across the full report so the user can select them by number. For each finding, give the number, file:line, and verdict. Then describe it in one of two ways:

- A simple finding, such as a rename or a small style fix: one sentence that says what is wrong and what to change. For example: "`recipes` holds only the filtered recipes, so rename it to `filteredRecipes`."
- A finding that needs more detail to approve or deny: two short sentences.
  - Problem: what goes wrong, with one concrete example.
  - Fix: what to change.

Findings from Bugs and Approach usually need the second way.

An Ask finding always uses three short sentences:

- Problem: what goes wrong, with one concrete example.
- Question: what the user must decide.
- Suggested Action: the answer that you recommend, and why.

For Skip, add the reason in a few words. Write each finding for a reader who saw only the report. Do not use requirement numbers, reviewer roles, or other labels that only the agents saw. Names from the code are fine.

If there is more than one code reviewer, also give the count from Step 5 for each code group finding. Put the Ask findings together at the end. If APPLY is true, add the verification result (pass, or the failing output), and list each edit in a file that you recorded in Step 1 with uncommitted changes. End with one line for each area: its finding count and its worst finding.

## Review areas

The first three areas are the code group. The next three areas are the other group. The last area is Approach.

**Bugs**: Defects that make the code do the wrong thing. Crashes, wrong results, null and undefined cases, off-by-one errors, race conditions, missing awaits, unhandled rejections, incorrect error handling, data loss, security holes (injection, missing auth or ownership checks, data that leaks between users), and resource leaks.

**Best practices**: Good practice for the languages, frameworks, and libraries in use. Type safety, correct use of framework APIs and lifecycles, performance (N+1 queries, missing indexes, heavy work in hot paths, extra change detection), transactions where data must stay consistent, input validation at trust boundaries, accessibility, and deprecated APIs. If a claim depends on current library behavior, do a web search to confirm it. Smells (judgement calls):
- Feature Envy: a function that uses the data of another module more than its own. Fix: move it to that data.
- Data Clumps: the same group of fields or parameters that always travel together. Fix: one type for the group.
- Primitive Obsession: a string or number that stands for a domain concept. Fix: a small type for the concept.
- Shotgun Surgery: one logical change that needs edits spread across many files. Fix: put what changes together in one module.
- Divergent Change: one file that changes for many unrelated reasons. Fix: split it so each part has one reason to change.
- Refused Bequest: a subclass or implementation that ignores most of what it inherits. Fix: composition in place of inheritance.

**Style adherence**: Whether the new code looks like the code around it. Formatting that tools do not fix, idioms, function and file structure, error and log message style, comment rules, and text rules from CLAUDE.md. Compare with nearby files in the same package, not with general preference. Names are the exception:

Names must be direct, clear, and descriptive. A reader who is new to the code, and who possibly does not speak English as a first language, must know from the name only what the thing is, holds, or does. A slightly longer name in plain words is better than an abbreviation or a clever word. This applies to each name that the change adds or changes: variables, parameters, functions, types, files, i18n keys, database columns, routes, procedures, jobs, settings, CSS classes, and test names. Unclear names in nearby code do not make a new unclear name acceptable. Keep the terms that the repo already uses for its own concepts. Do not report names that the change did not add or change. Never suggest a shorter name only to make it shorter. For each finding, give the name to use. If no clear name fits, the design is not clear, so say that.

**Functionality**: Whether the change does what the requirements say, from start to end. Report:
- Requirements that are missing or partial. Give the requirement number.
- Requirements that look implemented but are wrong. Give the requirement number.
- Behavior that no requirement asked for (scope creep).
- Gaps in the flow: a backend change with no frontend path (or the reverse), callers that were not updated, missing i18n keys, missing migrations or generated types, platforms the code runs on that the change does not handle, and UI states that are not handled (loading, empty, error, offline).
If both requirement lists say "None available.", report only the gaps in the flow, and say "No requirements available."

**Related code**: Code outside the diff that is similar to the changed code and must change with it, so that the codebase stays consistent. This applies to internal code and to user-facing code. Usually no import or call connects this code to the change, so you will not find it if you only follow references out from the diff. Do these steps:
1. List each item that the change adds or changes. Examples: a field, type, enum value, parameter, option, function, procedure, route, job handler, setting, error behavior, UI action, text string, or rule.
2. For each item, find its peers of these kinds:
   - Parallel: other things of the same kind. Sibling procedures or routes, other handlers of the same queue, other methods on the same service, other implementations of the same interface, other options of the same set. For a new field, choose an existing field of the same model and search for each place that handles it.
   - Counterpart: the other half of a pair. Import and export, serialize and parse, create and update, read and write, client and server, schema and migration, code and its tests, code and its docs.
   - Copy: the same knowledge kept in another place. A list, enum, schema, type, validation rule, default value, or text in another package or file.
   - Contract: code that expects a convention that the change affects. Error format, response shape, pagination, auth and ownership checks, naming.
   - Surface: each place where a user or a caller meets the changed area, also where no similar code exists yet. Examples: view, edit, print, share, export, import, search, public API, each platform the code runs on, emails, and background jobs.
   - Leftover: code that the change makes unused. Files, exports, functions, types, CSS, i18n keys, settings, and calls. The change it must get is removal.
3. For each peer, decide if it must get the same change. Report each missed peer as a finding. The evidence is the peer, and how it differs from the changed code.

Return this coverage table, with one row for each peer that you checked:

| Item | Peer (file:line) | Kind | How you found it | Status |
|---|---|---|---|---|

Status is one of: "changed", "not needed: {reason}", or "missed: finding {n}".

**Repo practice adherence**: Rules in CLAUDE.md, other documented standards (for example `CONTRIBUTING.md`), and patterns that the repo sets. File placement, package boundaries, import paths, file names and exports, areas where new code must not go, i18n rules, typecast rules, and the patterns of similar existing features (find them and compare). A broken documented rule is a violation. A difference from an undocumented pattern is a judgement call.

**Approach**: Whether the change solves the problem the way high quality engineering would. You are the skeptic. Doubt the approach, its assumptions, and the agent requirements. Do not accept the design of the change because it works. Do these steps:
1. Read the requirements before you read the diff. Write down how you would meet them if you designed the code for them from the start. Your design can change code under the change.
2. Read the diff and compare it with your design.
3. List the assumptions of the change. Examples: the shape of the data, how callers use the code, the limits of a library, and the reason that a step is necessary. Check each assumption in the code or the docs.
4. Ask these questions of the full change and of each part of it:
   - Is there a better approach, also one that shares no structure with the diff?
   - Would the task be easier, clearer, or more robust if code under the change was different? Examples: a shared type, the data model, a helper, a module boundary, or the order of a flow.
   - Is the change necessary at all?
   - Is each part worth the complexity that it adds?
   - Does an agent requirement make the solution worse? Would a change to it, or its removal, give a better solution?
   - Does a user requirement force a clearly worse design? Would a small change to it give a much better solution?
5. For each difference between your design and the diff, find what the diff loses because of its design. Examples: a false assumption, a case or caller that the approach does not handle, a requirement that it meets only partly, a weak point that breaks when nearby code changes, or a cost that the alternative removes. If the diff loses nothing, the difference is not a finding.
6. Find where the approach makes future changes difficult. Report only these two cases:
   - The approach blocks a next change that the repo already shows. Examples: a TODO, an open issue, the PR body, a requirement that says "for now", or a second case that already exists in parallel code.
   - The approach locks in a decision that is expensive to change later, such as a database schema, a stored data format, a public API, or a URL. Report these also without a known future need, because a fix later costs a migration.
   A future need with no evidence in the repo is speculative.

Report each hole in the approach. Give the alternative that closes it as the fix. An alternative that only differs from the diff is not a finding. The size of the alternative is not a reason to leave a finding out. For each finding, give the files that the alternative changes outside the diff, and what it costs. For a requirement change, give the requirement number and what the change removes. Leave duplication to "Related code". Leave bugs, style, and best practices to the other areas.

