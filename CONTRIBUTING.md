# Contributing

This repository is public. Its current files, every earlier version of them, and every commit message have to
make sense to a reader who has only the repository, and must say nothing about the people who work on it or the
machines they use. These rules apply to every contributor, human or AI agent. An agent working for someone
applies them to everything it writes here, including commit messages it drafts for that person.

## What belongs

Facts about the software:

- what the skill or the manifests do, the scenario that shows a behaviour, and the fix;
- public CI results, and public issue and pull request numbers;
- generic environment facts: operating system, CPU architecture, GPU vendor;
- sections, steps and plans that this repository itself defines and documents, such as the numbered sections
  and steps of `skills/app-to-mcp/SKILL.md`.

## What does not belong

- **People.** Names, user names and personal email addresses; who asked for a change, found a bug or reviewed
  it. For the author fields of your commits, use your GitHub noreply address.
- **Machines.** Host names, Tailscale DNS names, Tailscale and LAN IP addresses, and hardware copied from a
  real machine (an exact CPU or GPU model, a memory size, an OS build number). Where an example needs hardware,
  invent it, for example "Apple M4 Pro, 48 GB".
- **Local paths.** Absolute paths under a home folder. Write paths relative to the repository, or as `~/` or
  `$HOME` where any home folder is meant.
- **Private setup.** Assistant configuration, other internal tools, codenames and projects that are not part of
  this repository.
- **Where you tested.** Not which of your own machines ran it, but the generic environment: "on macOS,
  arm64".
- **Outside plans.** Task, step or roadmap numbers from plans that are not in this repository.
- **Secrets.** Keys, tokens, passwords and private keys, real or real-looking. Use clearly fake placeholders.

## Commit messages

- The title is imperative and says what changed: "Add ...", "Fix ...", "Remove ...".
- The body gives the problem, the scenario that shows it, and the fix, so that a reader with only the repository
  can understand and check it.
- No "X asked for this", no "found while testing on my machine", no number from a plan outside the repository.

The same rules apply to comments, docs, examples and test fixtures: use invented hosts, `example.com` addresses
and invented hardware.

## Checks

`scripts/check-hygiene.sh` scans the tracked text files (it skips binary files and symlinks) for generic leaks:
home-folder paths in Unix or Windows style and any letter case (including a Windows home reached from WSL or Git
Bash; the macOS Shared folder under Users passes), private key blocks, token shapes (GitHub, Hugging Face, `sk-`
keys, AWS access key ids, Slack), addresses at personal mail providers, Tailscale IPv4 and IPv6 addresses, and
Tailscale DNS names. It also flags any tracked file under `local/`, in any letter case, text or not. On a hit it
prints the file, the line and the name of the check, never the matched text, and exits non-zero. CI runs it on
every push and pull request (`.github/workflows/hygiene.yml`).

A `users` or `home` segment inside a URL passes. A root-relative route is flagged as a home-folder path when it
does not follow a letter, digit, underscore, period, tilde or hyphen (so after a space, a quote, a bracket, a
backtick or a colon, or at the start of a line), starts with `users` or `home`, or with a one-letter segment, or
`mnt` and a one-letter segment, followed by `users`, and has a segment of letters, digits, periods, underscores or
hyphens after `users` or `home`. Write such a route with its host, or reword it.

You can add your own personal items in `local/hygiene-patterns.txt`, one case-insensitive Python regular
expression a line (lines starting with `#` are comments). `local/` is git-ignored: never commit it or copy its
patterns into a tracked file. When the file exists, the script checks those patterns too. CI does not have it,
so it runs the generic checks only.

To check commit messages as you write them, save this as `local/commit-msg` and make it executable:

```sh
#!/bin/sh
exec "$(git rev-parse --show-toplevel)/scripts/check-hygiene.sh" --message "$1"
```

Then install it from the repository root with `ln -sf ../../local/commit-msg .git/hooks/commit-msg`.

The hook checks every line of the message file, `#` lines and anything below a scissors line included: git
removes those only when the message went through the editor, and keeps them in the commit for `git commit -m`
or `-F`. With `git commit -v` the diff below the scissors line is checked too; if it flags a line you are
removing, commit without `-v`. The hook also refuses a commit that would contain a file under `local/`, in any
letter case, as after `git add -f`.

When the check flags a fact about the software, reword it. When a pattern of your own flags a product word,
narrow the pattern rather than skipping the file.
