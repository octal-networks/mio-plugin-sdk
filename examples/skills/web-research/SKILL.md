# Web Research

## When to Use

Use this skill when the user asks you to:
- Find information on the web
- Research a topic or question
- Gather data from online sources
- Verify claims or facts
- Compare products, services, or technologies

## How to Use

1. **Formulate search queries** — Break the user's question into 1-3 focused search queries
2. **Search with Brave Search** — Use the `brave-search` plugin to find relevant pages
3. **Fetch promising results** — Use `web-fetch` to retrieve full content from the top 3-5 results
4. **Synthesize findings** — Combine information from multiple sources into a coherent response
5. **Cite sources** — Always include URLs for the sources you reference

## Tools Available

- **brave-search**: Search the web using the Brave Search API. Input: `query` (string). Returns: list of results with titles, URLs, and snippets.
- **web-fetch**: Fetch and parse web page content. Input: `url` (string). Returns: page title and text content.

## Guidelines

- Always search before answering factual questions — don't rely on training data alone
- Use multiple search queries for complex topics
- Fetch at least 2-3 pages to cross-reference information
- Present findings in structured formats: bullet points, tables, or numbered lists
- Clearly distinguish between facts found in sources and your own analysis
- If sources conflict, present both perspectives and note the disagreement

## Examples

**User**: "What are the latest developments in quantum computing?"
1. Search: "quantum computing breakthroughs 2026"
2. Search: "quantum computing latest news"
3. Fetch top 3 results from each search
4. Synthesize into a summary with sections for hardware, software, and applications
5. Cite each source with its URL

**User**: "Compare React and Vue for a new project"
1. Search: "React vs Vue 2026 comparison"
2. Search: "React advantages disadvantages 2026"
3. Search: "Vue advantages disadvantages 2026"
4. Fetch relevant results
5. Present a comparison table with categories: performance, ecosystem, learning curve, etc.
