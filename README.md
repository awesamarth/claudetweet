# claudetweet

An agent skill that lets Claude (or any coding agent) read X/Twitter posts, full threads and their replies. Paste a link instead of copy-pasting the whole thread.

Agents can't open x.com: it blocks them. claudetweet points the agent at the free [FxTwitter API](https://docs.fxembed.com/api/twitter/) instead. No login, no API key, no scraping, no scripts. It's just one `SKILL.md`.

## Install

```bash
npx skills add awesamarth/claudetweet
```

(`bunx skills add awesamarth/claudetweet` works too.)

Then give your agent a link:

> what are people saying in the replies here? https://x.com/user/status/1234567890

It reads posts, whole threads, replies, quote tweets, polls, long-form posts and media. It never posts anything.

## Credits

All the heavy lifting is done by [FxEmbed/FxTwitter](https://github.com/FxEmbed/FxEmbed). Consider supporting them.

## License

MIT
