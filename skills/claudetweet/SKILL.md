---
name: claudetweet
description: Read X/Twitter posts, full threads and their replies without the user copy-pasting anything. Use whenever the user shares an x.com or twitter.com link (or fxtwitter/vxtwitter/fixupx link), or asks you to read, summarize or discuss a tweet, thread or its replies. Fetching x.com directly fails for agents (login wall, JavaScript, blocking), so use this instead.
---

# claudetweet

Reads a post, its thread and its replies through the free [FxTwitter API](https://docs.fxembed.com/api/twitter/). No login, no API key. Needs `curl` and `jq`.

Don't fetch x.com or twitter.com directly. It won't work.

## Usage

Run the bundled script with the link the user gave you (`scripts/` is next to this file):

```bash
bash <skill-dir>/scripts/claudetweet.sh "https://x.com/user/status/1234567890"
```

It prints Markdown:
- **Thread**: the linked post plus its whole chain in order. That's the parent posts it replies to and the author's own follow-up posts. The post the user linked is marked `(linked post)`.
- **Replies**: replies from other people as a nested tree, sorted by likes. Each reply shows which thread post it answers.
- Quote tweets, polls, link cards, X Articles (long-form), community notes, media links and engagement stats.

Options:

| Flag | Use |
|---|---|
| `--no-replies` | Only the post and thread. Faster; use when the user only wants the post or thread. |
| `--max-pages N` | Pages of replies to fetch (default 5, about 30 replies per page). Raise it for big threads. |
| `--sort likes\|recency\|relevance` | Reply order (default `likes`). |
| `--json` | Raw JSON `{thread, replies}` if you need fields the Markdown leaves out. |

Any URL format works: x.com, twitter.com, mobile links, fxtwitter/vxtwitter/fixupx, with `?s=20` and similar suffixes, or a bare numeric ID.

## Media

Media comes back as direct URLs. For photos and video thumbnails (`pbs.twimg.com`), download the image and look at it if what's in it matters to the user's question. You can't watch videos. Say so if the video looks important, and work from the thumbnail and text.

## Without the script

If you can't run the script, call the API yourself:

- `GET https://api.fxtwitter.com/2/thread/{id}`: the post plus its thread, in `.thread[]`.
- `GET https://api.fxtwitter.com/2/conversation/{id}`: the post plus replies in `.replies[]`. It also includes the author's own thread posts, so drop IDs you already have from `.thread`. Each reply has `.replying_to.status` (its parent ID) for building the tree.
- Pagination: add `?cursor=<.cursor.bottom>` (URL-encoded). The API always returns a cursor, even on the last page, so stop when `.replies` comes back empty.

## Limits

- Deleted, private (protected) and some age-restricted posts can't be fetched. The script exits non-zero with FxTwitter's error message. Tell the user and ask them to paste the text.
- Very large reply sections are capped by `--max-pages`. Mention when you've only read part of them.
- FxTwitter is a free community service and can be slow or down. Retry once before giving up.

## How to answer

Answer what the user actually asked (summary, specific reply, opinion, and so on). Don't dump the whole output back at them. When you quote a post, attribute it with the @handle, and link to it when it's useful.
