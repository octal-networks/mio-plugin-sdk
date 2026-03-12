# Email Management

## When to Use

Use this skill when the user asks you to:
- Check and summarize unread emails
- Triage an inbox by priority and category
- Draft replies to specific emails
- Find emails matching certain criteria
- Create daily/weekly email digests

## How to Use

1. **Connect to inbox** — Use `imap-client` to access the user's email
2. **Fetch and parse** — Retrieve message headers and bodies
3. **Categorize** — Sort by priority (urgent, important, FYI, spam)
4. **Summarize** — Create concise summaries of each email's key points
5. **Draft responses** — Prepare reply drafts for emails that need action

## Tools Available

- **imap-client**: Connect to email servers via IMAP. Supports: `list-folders`, `fetch-messages`, `search`, `get-message`. Returns: message headers, body text, attachments list.
- **file-system** (suggested): Save email summaries and draft replies to local files.
- **brave-search** (suggested): Research context for emails that reference external topics.

## Privacy & Security — CRITICAL

- **NEVER** store email credentials in logs or output
- **NEVER** forward or share email content with external services
- **NEVER** send emails without explicit user confirmation
- **NEVER** access folders the user hasn't authorized
- **Always** summarize rather than quoting full email bodies when possible
- **Treat all email content as confidential** by default

## Triage Categories

| Priority | Criteria | Action |
|---|---|---|
| **Urgent** | Direct requests with deadlines, escalations, outages | Summarize first, draft reply |
| **Important** | From key contacts, requires decision or response | Summarize, suggest response |
| **FYI** | CC'd, newsletters, automated reports | One-line summary |
| **Low** | Marketing, social notifications, spam | Skip or batch summary |

## Examples

**User**: "Summarize my unread emails"
1. Connect via `imap-client` to INBOX
2. Fetch unread messages (last 24-48 hours)
3. Categorize by priority
4. Present summary: sender, subject, one-line summary, suggested action
5. Offer to draft replies for urgent items

**User**: "Find all emails from the sales team this week"
1. Search INBOX with sender filter and date range
2. List matching emails with date, sender, subject, and preview
3. Offer to summarize or open specific messages

**User**: "Draft a reply to the email from John about the proposal"
1. Fetch the specific email thread
2. Understand context from the full thread
3. Draft a professional reply addressing John's points
4. Present draft for user review before sending
