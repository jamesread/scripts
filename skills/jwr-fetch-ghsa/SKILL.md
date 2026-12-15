---
name: jwr-fetch-ghsa
description: Fetch private GitHub Security Advisories (GHSA) for this repo using GitHub, and read or post comments on them
---

# Fetching private GitHub Security Advisories (GHSA)

Private or draft security advisories for this repo are **repository-level**, not global. The global advisory APIs do not return them.

This skill refers to the example repo `OliveTin/OliveTin` which has a mix of public and private advisories. Replace with your own repo as needed, by checking the git origin.

## Prerequisites

- [GitHub CLI](https://cli.github.com/) (`gh`) installed and authenticated (`gh auth status`).
- Repo access that includes permission to view security advisories (e.g. maintainer or collaborator).

## Get one advisory by GHSA ID

```bash
gh api "/repos/OliveTin/OliveTin/security-advisories/GHSA-XXXX-XXXX-XXXX"
```

Replace `GHSA-XXXX-XXXX-XXXX` with the full advisory ID (e.g. `GHSA-fwhj-785h-43hh`).

Example with pretty-printed JSON:

```bash
gh api "/repos/OliveTin/OliveTin/security-advisories/GHSA-fwhj-785h-43hh" | jq .
```

## List all repository advisories

```bash
gh api "/repos/OliveTin/OliveTin/security-advisories"
```

Returns all advisories for this repo (including draft/triage/private). Pipe to `jq` to filter or format.

Add `?per_page=100` and `--paginate` when the repo has more than 30 advisories.

## Comments on an advisory

Advisory comments have a REST endpoint that is **not in GitHub's published REST docs**, so don't assume it is missing. It works on triage, draft and closed advisories.

List comments (oldest first):

```bash
gh api "/repos/OliveTin/OliveTin/security-advisories/GHSA-XXXX-XXXX-XXXX/comments" \
  --jq '.[] | "--- \(.user.login) \(.created_at[0:10])\n\(.body)"'
```

Each comment has `id`, `user.login`, `created_at`, `body` and `html_url`. An advisory with no comments returns `[]`; a wrong path returns 404.

Post a comment (it is posted as the authenticated `gh` user, and the reporter is notified). Write the body to a file first, then send it as JSON so quoting and newlines survive:

```bash
jq -Rs '{body: .}' comment.md \
  | gh api -X POST "/repos/OliveTin/OliveTin/security-advisories/GHSA-XXXX-XXXX-XXXX/comments" --input - \
  --jq '.html_url'
```

Posting is outward-facing: get the user's approval of the exact text first.

Edit one of your own comments in place, by its numeric `id` (from the list call, or the `#advisory-comment-<id>` suffix of `html_url`). This replaces the whole body, so send the full corrected text:

```bash
jq -Rs '{body: .}' comment.md \
  | gh api -X PATCH "/repos/OliveTin/OliveTin/security-advisories/GHSA-XXXX-XXXX-XXXX/comments/<id>" --input - \
  --jq '.updated_at'
```

Prefer an edit to a follow-up comment for a small correction, but only with the user's approval: the reporter was already notified of the original text.

### Match the maintainer's style

Before drafting a reply, read the maintainer's earlier comments on similar advisories (closed duplicates, "not a vulnerability" closures) and follow their wording:

```bash
gh api "/repos/OliveTin/OliveTin/security-advisories/GHSA-XXXX-XXXX-XXXX/comments" \
  --jq '.[] | select(.user.login == "jamesread") | .body'
```

On OliveTin, closure comments typically:
- open with "Thanks @reporter for the report, and for …";
- use the first person ("I've confirmed …", "I'm closing this as …");
- link the relevant SECURITY.md section, e.g. `https://github.com/OliveTin/OliveTin/blob/main/SECURITY.md#duplicate-reports`;
- name the canonical advisory and say "I've added you to the credits on GHSA-…" when crediting.

## Credits on an advisory

`PATCH` the advisory with a `credits` list. It **replaces** the whole list, so include the existing credits too:

```bash
echo '{"credits":[{"login":"original-reporter","type":"reporter"},{"login":"duplicate-reporter","type":"finder"}]}' \
  | gh api -X PATCH "/repos/OliveTin/OliveTin/security-advisories/GHSA-XXXX-XXXX-XXXX" --input - \
  --jq '[.credits_detailed[] | "\(.user.login)/\(.type)/\(.state)"]'
```

This also works on published advisories. A new credit shows as `pending` until the person accepts it. On OliveTin, reporters of closed duplicates are added to the canonical advisory as `finder`.

## Closing an advisory

```bash
echo '{"state":"closed"}' | gh api -X PATCH "/repos/OliveTin/OliveTin/security-advisories/GHSA-XXXX-XXXX-XXXX" --input -
```

On OliveTin, clear any `[status:...]` tag first with `scripts/ghsa_status.py <GHSA-ID> clear`.

## What does *not* work for private advisories

- **Global REST API**  
  `gh api /advisories/GHSA-xxxx-xxxx-xxxx` → 404 for repo-only advisories.

- **GraphQL `securityAdvisory(ghsaId: "...")`**  
  Resolves only **global** (published) advisories; returns null for repo-only/draft.

- **`gh advisory view`**  
  Not available in all `gh` installs; when present, it typically queries global advisories only.

So for any GHSA that might be private or in triage/draft, use the **repo path** above.

## Repo-specific API reference

- [GitHub REST API: Get a repository security advisory](https://docs.github.com/en/rest/security-advisories/repository-advisories#get-a-repository-security-advisory)
- [List repository security advisories](https://docs.github.com/en/rest/security-advisories/repository-advisories#list-repository-security-advisories)
- [Update a repository security advisory](https://docs.github.com/en/rest/security-advisories/repository-advisories#update-a-repository-security-advisory) (state, summary, credits)
- Comments: `GET`/`POST /repos/{owner}/{repo}/security-advisories/{ghsa_id}/comments`, and `PATCH .../comments/{id}` to edit. Not documented, but tested working on 2026-12-10.
