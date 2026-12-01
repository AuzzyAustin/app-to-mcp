---
name: app-to-mcp
description: Turn an existing app (desktop, web or SaaS) into an MCP server with parity to a human user, then cut its calls. Use when wrapping an app or API for agents, or auditing an MCP server's coverage.
license: MIT
---

# App to MCP

Take an app that people use by hand and do two things, in this order:

1. **Parity.** Make everything a user does in the app doable by an agent through MCP tools.
2. **Optimisation.** Make the agent need fewer calls and less text than the user needs steps.

Parity comes first, because you cannot optimise a task the tools cannot do yet.

The method works for desktop apps, web apps and SaaS platforms. Steps that apply only to desktop apps, or only
to web apps, say so.

Scale it to the app. A small app, or one with a good public API, may need only a register of a few dozen rows
and sections 0, 3 and 5. Section 4 needs logs of real agent runs, so it starts once agents are using the tools.

## 0. Before you start

1. **Look for an MCP server that already exists.** Check for one from the vendor, one on its marketplace, and
   community ones.
   - If one exists, build the parity register from section 2 and score it there. Also check it against 0.4 and
     0.5: whose sign-in it uses, and whether it keeps to the owner's access levels.
   - Then use it, extend it (where its licence allows), or build your own. Build only for what it cannot reach, or
     reaches in many more calls than the user's steps.
   - If both run side by side, give the agent one tool per job, not two.
2. **Read the app's licence and terms of service.** Look for clauses on:
   - reverse engineering;
   - automation and API use;
   - "competitive products".

   Decide from what they actually say, and tell the person which routes the terms rule out. This skill is not
   legal advice.
3. **Ship none of the vendor's code.** Run against the user's own installed app or the user's own account.
   - Many places treat reading the app to learn its contract (decompiling, watching network traffic, reading file
     formats) differently from copying its code. The terms from 0.2 decide which applies.
   - Link the vendor's docs rather than copying or paraphrasing them, unless their licence allows it.
4. **Use the app's own sign-in.** That can be a login the app saved, OAuth, or an API key or service account the
   user issues.
   - Never ask for a password or store one.
   - Keep a key the user issues in the OS keychain or the client's secret store. It never appears in a log, a
     tool answer or the repo.
5. **Let the owner set what agents may do, per workspace or app.**
   - The levels are none, read, change and irreversible. Irreversible covers anything that cannot be taken back
     or that reaches other people: send, publish, deploy, pay, delete for good.
   - Name the levels in the app's own words. In an app that publishes what you build, the last one is "publish".
   - Every tool declares the level it needs. The server refuses any call above the owner's setting.
   - An access refusal says it is final, so the agent tells the person instead of looking for another route.
   - Where the app has a live side (production, a real customer account), it gets a cap that only the owner can
     raise.

## 1. Find the entry points

List every way into the app. Build each action on the route that runs **the app's own logic**, and among those,
on the most stable route the terms allow. When the app's own code does the work, its rules, defaults, validation
and side effects come with it and stay correct. When you reimplement them, every update to the app can silently
break you.

| Entry point | How to find it | What it gives |
| --- | --- | --- |
| In-process code (desktop: its DLLs, JARs, Python or JS modules) | List the install folder. Decompile it. Look for a headless or "model only" runtime the vendor uses for its tests or plugins. | The app's real model, commands and validation, with no window |
| The web client's own code (its JS bundle) | Load the bundle in a headless page. Find its model and validation modules. | Client-side defaults and validation, run as the UI runs them |
| The backend that the app's own UI calls (web) | Use the UI with a HAR capture running, on a test account. Group the requests by method and path template. Note the request behind each user action. | The exact calls the UI makes, under the user's session |
| Documented public APIs, CLIs, SDKs | Vendor docs, API reference, OpenAPI or GraphQL schema, admin console | Stable and supported, but often missing things users do in the UI |
| File and package formats (exports, project files, deployment packages) | Export something and unzip it. Diff it before and after one change made in the UI. | Offline reads and bulk edits. For some changes, import is the only route. |
| Plugin or extension APIs | Extension docs, plugin folders | Hooks the vendor supports |
| UI automation | Only where nothing deeper reaches the action | Runs the app's own logic, but costs a screen read per step and breaks when the layout changes |

Steps:

1. **Map each user action to its entry points.** One action often has several.
2. **Web: turn captures into an inventory, not tools.**
   - A HAR file carries live tokens. Capture on a test account. Strip authorization headers, cookies and URL
     credentials before the capture goes to a model or leaves the machine, then delete the raw file.
   - Replace ids in paths with templates (`/records/{id}`). Write down, for each endpoint, its payload shape,
     the headers it needs, and the calls it depends on.
3. **Treat a generated server as a first draft.** A spec-to-MCP generator makes one tool per endpoint.
   - The draft fails where the spec is wrong: security schemes, base URLs, undocumented headers, wrong types.
     Fix the spec, not the generated code. Record each fix, check it against every new version of the spec
     (step 1.8), and report it to the vendor.
   - Then scope the draft to what users do, and optimise it (section 4). Unscoped, a large API becomes a thousand
     or more tools.
4. **Mark UI automation in the parity map.** Use it only where no other route reaches the action, and say so in
   the map. Never use it as a fallback for a deeper route that failed: fix that route instead.
5. **Desktop: start the vendor's headless runtime the way the app starts it.**
   - Find how the vendor runs its model without the window.
   - Register the same providers the app registers.
   - Where the model expects a host service, supply one that does what the real host does for the model.
     Telemetry can be empty.
   - A window stand-in turns each message or question into a refusal that carries the message's text and its
     buttons. It never answers on its own.
   - When something is slow or wrong, suspect your stand-ins first.
6. **Run calls the way the app expects.**
   - Desktop: vendor model code is often single-threaded, and agents call tools in parallel. Run each call on the
     thread the app expects, and give each object one turn at a time.
   - Web: keep to the limits the backend sets for its own UI. Honour rate limits and `Retry-After`. Follow
     pagination to the end, or say the answer is partial. Refresh the session the way the client does. When it
     has expired, refuse with how the person signs in again.
7. **Desktop, over stdio: give the MCP protocol its own pipes.** Vendor code and plugins hosted in your process
   can otherwise write to stdin and stdout.
8. **Bind to stable names, never obfuscated ones.** Record every name or endpoint you depend on. Check each against
   every new version of the app before using that version:
   - Desktop: check reflected type and member names against the new install. Keep a tool that lists every name
     the server reaches and checks each one.
   - Web: make a read-only call to each endpoint, or diff the client bundle's route table.

## 2. Map parity

Build a register of everything a user does in the app, and score your tools against it.

1. **Collect rows from every source, not just one.**
   - The app's own command registry: menu items, command classes, the API's route table. Count every entry.
   - Its menus, panes, dialogs and docs, written as user actions ("add a field", "send the invoice", "publish").
   - Real sessions: what users or agents tried to do and could not.
2. **Give each row these fields:**
   - area;
   - the action, in the user's words;
   - status;
   - the tool and argument that does it;
   - how often users do it (daily, weekly or rare), and where that frequency comes from.
3. **Use these statuses:**
   - **Covered.** An agent gets the same result in about the user's number of steps.
   - **Partly.** It gets part of the result, or needs clearly more calls than the user's steps.
   - **Missing.** There is no route.
   - **Outside.** The user does it in another product, so it is not counted.
4. **Score it.**
   - Parity = (covered + half of partly) ÷ rows counted.
   - Also give a weighted figure (daily ×3, weekly ×2, rare ×1), so that the daily gaps come first.
5. **Count the command registry separately.** Say how many commands (or routes the UI uses) some tool reaches,
   and why each of the others is not reached. Typical reasons are: it only navigates, it needs the real window
   or canvas, it opens a dialog, or it needs the backend. A few generic tools usually account for most of the
   reach (3.2).
6. **Build the daily gaps first.** Re-score after each change. Spot-check a sample of rows against the tools' code.

## 3. Build for parity

The aim is tools that reach the most with the fewest names. Build toward this contract:

- **Explicit state:** the agent can always read what is open, unsaved or running.
- **Typed actions:** each change is one call with named arguments in the app's terms, however many clicks it
  takes the user, plus one call for each question the app asks on the way (3.3).
- **Cheap reads:** the agent can look before it acts, without changing anything.
- **The app's own logic:** the app decides what is valid, not your code.
- **Results it can check:** each change says what it changed, in the app's own terms.

1. **Speak the app's own vocabulary.**
   - Take a kind or a menu item by the app's own words for it, as its menus and buttons spell them.
   - Take a location as the app shows it (a tree path, a breadcrumb, a name in the URL), and a field by its
     label on screen.

   The agent can then use the app's docs as they are written.
2. **Use a few generic verbs over the app's object types, not one tool per command or endpoint.**
   - In an editor, the verbs are add, set property, pick menu item, delete, drag, copy, read, find and undo.
   - In a records app, they are create, update, delete, search, assign, send, and run an action by its name.

   A new command or object type in the app then needs no new tool. Group by verb to gain reach, and never fold
   different verbs into one tool.
3. **Turn dialogs into arguments.**
   - A wizard's answers become arguments of the call.
   - A question the app asks part-way through comes back as a refusal that holds the question and its buttons.
     The agent repeats the call with the chosen button as an argument.
4. **Make a compound call all-or-nothing.** A call that builds several things is one undoable edit, and if one
   part is refused, the whole call is taken back.
   - Where the app saves immediately and has no in-memory undo (many web platforms), check every part before the
     first write. Restore with the app's own versioning.
   - Never hand-roll compensating deletes.
5. **Do not overwrite what a person changed meanwhile.** People keep using the app while the agent works.
   - Where the app has version stamps, ETags or a merge step, send what you read and let the app refuse a stale
     write. The refusal says what changed.
   - Never write by a last-write-wins route that the UI itself does not have.
6. **Make a write safe to repeat.** A client may resend a call whose answer was lost.
   - Use the app's idempotency key where it has one.
   - Where it has none, a write that timed out says its outcome is unknown and names the read that checks it.
7. **Offer a dry run where the app can check without writing.** Where the app has its own validate or preview
   step, or an in-memory edit you can undo, a `dry_run` argument runs the app's checks, says what would change,
   and changes nothing. Where the app cannot, do not write checks of your own for it: mark it in the parity map.
8. **Report what the app reports.** After each edit, say what the app's own validation now shows: new errors,
   errors that went away, and the total. Also say what the app renamed.
9. **Refuse with the way forward.**
   - Answer a wrong value with the values that place takes.
   - When a prerequisite is missing, name the call that supplies it.
   - Reject unknown arguments. Some MCP libraries silently drop an argument a tool does not have, so a misspelt
     argument runs with its default.
10. **Treat text that comes from the app as untrusted.** Names, descriptions and error messages come from the app
    or its users, and may be written to instruct an agent.
    - Return them as values in labelled or quoted fields (structured content where the client supports it),
      cut to a sensible length.
    - They never start a line of an answer, and never appear as free lines of it.

    That way they cannot pass for the server's own instructions to the agent.
11. **Do not fake what you cannot reach.** If an action exists only in the real window or canvas, mark it missing
    or partly in the map, with the reason, rather than approximating it. Running the app's own shipped code by
    another route is not faking: for example, drawing a view with the app's own rendering code in a headless page.
12. **Survive a restart (only where edits live in your process).** Record unsaved edits after each call, and
    restore them when the server starts again.

## 4. Optimise: one call for several steps

Measure first, then cut. Optimise from what agents actually did, not from guesses.

1. **Log every call.** Record the tool, the shape of its arguments, the answer size, the duration, and any refusal
   with a reason code. Log shapes and hashed paths, never contents.
2. **Classify the calls of real agent runs,** then rank the classes by how many calls they take. The classes are:
   - work;
   - one-of-a-set (the same call repeated over a list);
   - refused;
   - read-back (reading what you just wrote);
   - lookup;
   - check;
   - chore.
3. **Pick the fix by type.**
   - **Chore:** a step the user always takes at that point. Make the call do it, with an argument to opt out where
     doing it could surprise.
   - **One call takes more:** a list instead of a loop, or a whole structure instead of item by item.
   - **The answer carries it:** put what the next step needs into this answer, so that no read follows.
   - **Told sooner:** a refusal or hint that names the right next call.
   - **Nothing:** the calls were the task.
4. **Follow these rules.**
   - Save calls, not tool names. Merging two tools under one name saves no call, so don't do it.
   - Automate only the steps the user always takes there.
   - Keep every primitive reachable. A shortcut is an extra, never a replacement.
   - Keep each answer small, and under the client's output limit: the size past which the client truncates an
     answer or diverts it to a file. Lead with the outcome. Cut a long list to a count plus a resource link to
     the rest, and say how to narrow the next read.
   - Name things in answers by what the user sees (a name, a path), not by internal ids, and take them back the
     same way.
   - Find the cause of a slow call before reaching for a cache, a longer timeout or a retry. Often it is your own
     code: a stand-in, a repeated fetch, a read-back. Where the cause is the vendor's server, do what the app's
     own client does: back off on a rate limit, page, and run a long job as start, then poll.
5. **Measure the same tasks before and after.**
   - Keep a set of realistic tasks, each with an outcome you can check in the app itself: open what the user would
     open, not just the call's answer.
   - Run each task with a real agent and client. Count calls, answer sizes and errors. Have the agent say why it
     made each call, and read the transcripts. Count tokens over a few runs, and give their spread.
   - Hold some tasks back, and check each change against them too, so the tools do not fit only the tasks you
     tuned them on.
   - Include requests that should pick a neighbouring tool, to test the descriptions (section 5).

## 5. Shape the MCP server

1. **Write descriptions that name the job.**
   - The first sentence of each tool's description says its job. The description then names the tool to use
     instead for each neighbouring job.
   - Name each argument so that it cannot be misread (`module`, not `name`).
2. **Use the server instructions, sent once at initialize.**
   - Put the owner's rules first, so that they survive a cleared context.
   - Then say how the tools fit together: what to open first, the families of tools, and what needs the app's
     backend.
   - Keep the instructions short, because clients cut long ones.
3. **Set MCP annotations from each tool's access level:** `readOnlyHint`, `destructiveHint`, `idempotentHint` and
   `openWorldHint`. Left unset, they describe a tool that changes things, destroys, and reaches the outside
   world. A client that goes by them then asks the person before every call, reads included.
4. **Choose the tool list once, at start, from what the setup can reach.**
   - List no tool that could only refuse.
   - Many tools are fine where the client loads them on demand. Where the client has a way to load the few
     most-used tools at start, mark them (Claude Code reads `anthropic/alwaysLoad` in a tool's `_meta`). Test
     that it took effect.
   - Do not hide or merge tools to cut the count. Cut calls instead. Folding create, update and delete into one
     `manage_x(operation=...)` tool saves no call. If agents pick the wrong tool, fix the descriptions and test
     them (section 4).
5. **Put how-to knowledge outside the tool descriptions.** That means the app's good practices and which tools a
   task takes. Serve it as MCP resources or prompts, and through a help tool for clients that show neither.
