# warehouse: the command line of Analyzify Data Warehouse

`warehouse` does in a terminal what the warehouse app does in the browser: add sources, load data into your BigQuery, run and follow jobs, and fix what needs attention. It is built for people and for AI assistants (Claude Code, Claude in Chrome): every command answers in JSON when its output is piped, and [`llms.txt`](llms.txt) describes every command for an assistant.

A ready-made skill for Claude is in [`skills/warehouse-onboarding`](skills/warehouse-onboarding/SKILL.md).

## Install (macOS and Linux)

```sh
curl -fsSL https://raw.githubusercontent.com/analyzify/warehouse-cli/main/install.sh | sh
warehouse version
```

The script picks the right file for your computer, checks its SHA-256 and installs it to `~/.local/bin` (or `/usr/local/bin`). Prefer to do it by hand? Download `warehouse-<os>-<arch>` and `SHA256SUMS` from the [latest release](https://github.com/analyzify/warehouse-cli/releases/latest), check the sum, `chmod +x` it and put it on your `PATH`.

## Log in

1. In your warehouse app: **Settings ▸ API keys ▸ Create API key**. Choose **Write** to onboard and **Read** to only look. Copy the `whk_…` secret; it is shown once.
2. Find your app's address: on warehouse.analyzify.com open your team, then your warehouse, then **Open your app**, and copy the address the browser shows. That address is the `--host`; warehouse.analyzify.com itself is not.
3. In a terminal (paste the key at the hidden prompt):

```sh
warehouse login --host https://<your app address> --profile <name>
warehouse whoami --profile <name>
```

Use one profile per warehouse app (`--profile`, or `export WAREHOUSE_PROFILE=<name>`). In scripts: `printf %s "$WAREHOUSE_KEY" | warehouse login --key-stdin --host … --profile …`.

## Load data

```sh
warehouse catalog summary                                  # the products the app can load
warehouse sources list                                     # who each source signs in as, its accounts and jobs
warehouse load-data --platform google --product ga4        # a new sign-in: prints a link, waits for your click
warehouse load-data --source <source-id>                   # the accounts of a source
warehouse load-data --source <source-id> --account <id>    # one job per account into your destination
warehouse jobs run <job-id>
warehouse jobs get <job-id>                                # state, tables, days read
warehouse needs-you                                        # what needs a fix, and how
```

Every command:
- `--json` gives JSON;
- `-o table` gives a table;
- `--dry-run` shows the request without sending it;
- `--help` shows its options.

`warehouse describe` prints every command.

## What a key can and cannot do

A **Write** key can do the workspace's work: sources, accesses, storages, destinations, jobs, checks, runs, activity. A **Read** key can only read.

No key can touch members and invites, sign-in settings, App settings, email settings, platform apps or API keys; those need a person in the browser. A platform's own sign-in page ("Allow", a passkey) also needs the person: `load-data` prints the link and waits.

Revoke a key at any time in **Settings ▸ API keys**; it stops at once.

## When the command line cannot do it

Steps that live in a browser, such as a platform's "Allow" page, switching on an API in Google Cloud, or the app's member and sign-in settings, are done in your own signed-in Chrome. An AI assistant can drive it over the Chrome DevTools Protocol: in Claude Code, `claude mcp add chrome-devtools -- npx -y chrome-devtools-mcp@latest`, or use the Claude in Chrome extension. The skill in [`skills/warehouse-onboarding`](skills/warehouse-onboarding/SKILL.md) says when and how, and stops for you on a passkey or "Verify it's you".

## Versions

Each release here matches a version of the warehouse app (`v2026.12.20.8` = app 2026.12.20.8). A newer CLI works with an older app for the commands both know.
