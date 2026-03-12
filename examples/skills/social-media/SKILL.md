# Social Media Management

## When to Use

Use this skill when the user asks you to:
- Draft social media posts (Twitter/X, LinkedIn, Instagram captions)
- Create a content calendar or posting schedule
- Analyze trending topics or hashtags
- Repurpose long-form content into social posts
- Write thread-style breakdowns of complex topics

## How to Use

1. **Understand the platform** — Each platform has distinct tone, length limits, and audience expectations
2. **Research trends** — Use `brave-search` or `web-fetch` to check current trends and competitor content
3. **Draft content** — Write platform-appropriate copy with hooks, hashtags, and calls to action
4. **Format for platform** — Respect character limits (X: 280 chars, LinkedIn: 3000 chars) and formatting conventions
5. **Suggest scheduling** — Recommend optimal posting times based on platform best practices

## Tools Available

- **web-fetch**: Fetch web page content for research and trend analysis. Input: `url` (string). Returns: page title and text content.
- **brave-search**: Search for trending topics, competitor content, and hashtag research. Input: `query` (string). Returns: search results.
- **file-system** (suggested): Save drafted content and calendars to local files.

## Guidelines

- Match tone to platform: professional for LinkedIn, conversational for X, visual-first for Instagram
- Include 3-5 relevant hashtags per post (fewer for LinkedIn, more for Instagram)
- Write hooks in the first line — the preview text determines engagement
- For threads, number each post and ensure each stands alone while building a narrative
- Always suggest A/B variants when drafting important posts
- Respect brand voice if the user has specified one

## Platform Quick Reference

| Platform | Max Length | Tone | Best Practices |
|---|---|---|---|
| X (Twitter) | 280 chars | Conversational, punchy | Hooks, threads, 2-3 hashtags |
| LinkedIn | 3,000 chars | Professional, insightful | Stories, data points, 3-5 hashtags |
| Instagram | 2,200 chars | Visual, aspirational | Strong CTA, 10-15 hashtags in comment |
| Facebook | 63,206 chars | Community, conversational | Questions, stories, minimal hashtags |

## Examples

**User**: "Write a LinkedIn post about our new AI product launch"
1. Ask about key features, target audience, and brand voice
2. Draft 2-3 variants with different hooks
3. Include relevant hashtags and a call to action
4. Suggest optimal posting time (Tue-Thu, 8-10am)

**User**: "Create a week of Twitter content about developer tools"
1. Research trending dev topics via `brave-search`
2. Draft 7 posts with varied formats: tips, questions, hot takes, threads
3. Include engagement hooks and relevant hashtags
4. Present as a calendar with suggested posting times
