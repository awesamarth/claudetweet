---
name: claudetweet
description: Read X/Twitter posts, threads and replies from a link, no copy-pasting needed. Use when the user shares an x.com or twitter.com link or asks about a tweet, thread or its replies.
---

# claudetweet

x.com blocks agents, so don't fetch it. Use the free FxTwitter API instead (no key needed). The post ID is the number after `/status/` in the link.

**Thread:** `curl -s https://api.fxtwitter.com/2/thread/{id}`
`.thread[]` is the post's whole chain in order: the posts it replies to plus the author's follow-ups.

**Replies:** `curl -s https://api.fxtwitter.com/2/conversation/{id}`
- `.replies[]` is sorted by likes. Add `ranking_mode=recency` for newest first. It also contains the author's own thread posts, so skip IDs already in `.thread`.
- `.replying_to.status` is each reply's parent ID; use it to build the reply tree.
- More pages: add `cursor=<.cursor.bottom>` (URL-encoded). A cursor is always returned, so stop when `.replies` comes back empty.

Responses are verbose, so trim them with jq:

```bash
jq '[.thread[]?, .replies[]?] | map({id, user: .author.screen_name, text, likes, parent: .replying_to.status, quote: .quote.text, media: [.media.all[]?.url]})'
```

Posts can also have `.quote`, `.poll`, `.article` (long-form posts) and `.community_note`. Photos and videos can be downloaded from `.media.all[].url`.

If `.code` isn't 200, the post is deleted, private or unavailable. Tell the user and ask them to paste it.
