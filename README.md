# claudetweet

An agent skill that lets Claude (or any coding agent) read X/Twitter posts, full threads and their replies. Paste a link instead of copy-pasting the whole thread.

Agents can't just open x.com: they hit a login wall, a JavaScript-only page or a block. claudetweet goes through the free [FxTwitter API](https://docs.fxembed.com/api/twitter/) instead. No login, no API key, no scraping.

## Install

```bash
npx skills add awesamarth/claudetweet
```

(`bunx skills add awesamarth/claudetweet` works too.)

Then just give your agent a link:

> what are people saying in the replies here? https://x.com/user/status/1234567890

## What it reads

- The post and its whole thread, in order (parent posts plus the author's follow-ups)
- Replies as a nested tree, sorted by likes
- Quote tweets, polls, link cards, X Articles, community notes
- Photo, video and thumbnail URLs, plus engagement stats

It reads. It never posts.

## Use the script directly

```bash
bash skills/claudetweet/scripts/claudetweet.sh "https://x.com/user/status/1234567890"
bash skills/claudetweet/scripts/claudetweet.sh 1234567890 --no-replies
bash skills/claudetweet/scripts/claudetweet.sh <url> --max-pages 10 --sort recency
bash skills/claudetweet/scripts/claudetweet.sh <url> --json
```

Requires `curl` and `jq`.

## Limits

Deleted, protected and some age-restricted posts can't be fetched. FxTwitter is a free community service, so it can occasionally be slow or down.

## Credits

All the heavy lifting is done by [FxEmbed/FxTwitter](https://github.com/FxEmbed/FxEmbed). Consider supporting them.

## License

MIT
