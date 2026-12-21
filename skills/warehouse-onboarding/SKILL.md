---
name: warehouse-onboarding
description: Use when onboarding a client into Analyzify Data Warehouse, or loading, checking or fixing their data sources and jobs with the `warehouse` command line ("onboard client X", "load GA4 for …", "why is this job failing", "add Search Console"). Drives the warehouse CLI, and the person's Chrome for the steps a platform keeps in the browser.
---

# Onboard a client with the `warehouse` command line

You work in the client's **Analyzify Data Warehouse** app through the `warehouse` command line. It reads and changes the app through an API key. Steps that a platform keeps in the browser (Google's "Allow", a passkey, switching on an API in Google Cloud) are done in the person's own Chrome: use Claude in Chrome or the Chrome DevTools tools. Only a passkey or a "Verify it's you" prompt needs the person's hand.

## 0. Before anything

1. Check the CLI: `warehouse version`. If missing, install it: `curl -fsSL https://raw.githubusercontent.com/analyzify/warehouse-cli/main/install.sh | sh`.
2. Check the login: `warehouse whoami --profile <client> --json`. It needs role `WRITE` to onboard.
   - **The host is the client's own app address, never warehouse.analyzify.com.** warehouse.analyzify.com is only the setup site where warehouses are created. Each client's app has its own address: on warehouse.analyzify.com open the client's team, then the warehouse, then **Open your app**, and copy the address the browser shows (for example `https://analyzify-<client>-xxxxx.<region>.run.app`). If you do not know it, ask the person for it. Never guess it, and never suggest a client name you were not given.
   - If there is no login, ask the person to create a key in the app (**Settings ▸ API keys ▸ Create API key**, role Write). Then they run `warehouse login --host <app address> --profile <client>` and paste the key at the hidden prompt.
   - Never ask for the key in the chat, never print it, never write it to a file.
3. Learn the commands: run `warehouse describe` once (or read `llms.txt`). Never guess a command, flag or id.
4. Use `--profile <client>` on every command (or `export WAREHOUSE_PROFILE=<client>`) and `--json` for every answer you parse.

## 1. Look before you change

```sh
warehouse catalog summary --json       # products the app can load, by platform
warehouse sources list --json          # existing sources: typeId, signsInAs, accounts, jobs, state
warehouse destinations list --json     # where data goes (normally one BigQuery)
warehouse storages list --json         # where files are kept (normally one bucket)
warehouse jobs list --json             # what already loads
warehouse needs-you --json             # what needs a fix now
```

Write down what already exists, so you never make a duplicate source or job.

## 2. Make or reuse a source for each product

- **Reuse** an existing source of that product whose `signsInAs` is the right account and whose state is OK.
- Otherwise `warehouse load-data --platform <platform> --product <product> --json`:
  - It prints a sign-in link and **waits** (10 minutes by default; `--wait 20m`).
  - Open the link in the person's Chrome. Choose the account that can read the client's data, and press Allow.
  - If Google asks for a passkey or "Verify it's you", stop and ask the person to do it, saying which tab.
  - The command continues by itself and prints the new source.

## 3. Load the accounts

```sh
warehouse load-data --source <source-id> --json                                  # lists the source's accounts
warehouse load-data --source <source-id> --account <id> [--account <id> …] --json   # one job per account
```

- **Only load the accounts the person asked for.** A login can see many clients' accounts.
- `--destination` and `--storage` are needed only when the workspace has more than one.

## 4. Run and follow

```sh
warehouse jobs run <job-id> --json
warehouse jobs get <job-id> --json      # poll every 30 s: state RUNNING → OK (or FAILING); summary.daysRead grows
```

Stop polling at OK, or at FAILING (then go to step 5), or after 15 minutes (then report what is still running).

## 5. Fix what needs attention

`warehouse needs-you --json` lists each problem with its fix:

| Fix | What you do |
|---|---|
| A link to a page in Google Cloud or the platform (e.g. "Switch on the Merchant API") | Open it in Chrome, do the action (press Enable, …), wait a minute, then check again: `warehouse checks last --kind SOURCE --id <id> --json`, or `warehouse sources check <id> --json` |
| "Sign in as an Admin" (Merchant Center registration) | Run the source's sign-in again with an Admin of that account (`warehouse sources sign-in …`), with the person clicking Allow, then check again |
| "Read the failed days again" | `warehouse jobs load-again …` or the table's read-again command (see `warehouse describe`) |
| A login refused by the platform | Tell the person which account needs which role on the platform. You cannot grant platform roles |

## When the command line cannot do it: use the browser (Chrome over CDP)

Some steps are not in the command line, on purpose or because they happen on another site. Do them in the person's **own signed-in Chrome**, driven over the Chrome DevTools Protocol (CDP), then go back to the command line:

| Step | Where |
|---|---|
| A platform's sign-in page ("Allow", choosing the Google account) | The link `load-data` / `sources sign-in` prints |
| Switching on an API, billing, IAM in Google Cloud | The link `needs-you` gives, in console.cloud.google.com |
| Members and invites, sign-in settings, App settings, email, platform apps, API keys | The warehouse app itself (a key can never do these) |
| Anything the command line refuses with exit 4 (not allowed for a key) | The same page in the warehouse app |

How to get a browser you can drive:
- **Claude Code:** add the Chrome DevTools MCP server once, `claude mcp add chrome-devtools -- npx -y chrome-devtools-mcp@latest`. It opens or attaches to Chrome and gives you navigate, click, fill and screenshot tools.
- **Claude in Chrome:** the extension acts in the tab the person has open.

Rules in the browser:
- Work only in the person's own session. Never type passwords.
- If a passkey, "Verify it's you", 2-step code or captcha appears, stop. Bring that tab to the front, tell the person exactly what to click, and wait.
- Take a screenshot before and after anything that changes a setting, and show it in your report.
- When the browser step is done, return to the command line and check again (`warehouse checks last …` / `warehouse needs-you`) instead of trusting the page.

## 6. Report

End with one table: product · account · job id · state · days read · what (if anything) still waits on a person, with the exact link and the click needed.

## Rules

- **Change only what the person asked for.** Never archive, rename or change records you did not create, unless asked.
- **Use `--dry-run` first** for anything that changes more than one record, and show it.
- **Never print, store or paste the API key.**
- **Members, sign-in settings, API keys, email and platform apps are not possible with a key.** Say so and point the person to the app.
- **If a command fails,** read its JSON error (`code`, `message`). Exit codes: 3 = the key is unknown or revoked; 4 = not allowed for this key or role; 5 = not found; 7 = rate limited (wait and retry once).
