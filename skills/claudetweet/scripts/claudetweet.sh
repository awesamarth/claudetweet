#!/usr/bin/env bash
# claudetweet: read an X/Twitter post, its thread and its replies as Markdown.
# Uses the free FxTwitter API (https://docs.fxembed.com). No login, no API key.
# Needs: curl, jq.
set -euo pipefail

API="${FXTWITTER_API:-https://api.fxtwitter.com}"

usage() {
  cat <<'EOF'
Usage: claudetweet.sh <tweet-url-or-id> [options]

Options:
  --no-replies      Only fetch the post and its thread, skip replies
  --max-pages N     Max pages of replies to fetch (default: 5)
  --sort MODE       Reply order: likes (default), recency, relevance
  --json            Print raw JSON ({thread, replies}) instead of Markdown
  -h, --help        Show this help

Accepts x.com, twitter.com, fxtwitter.com, fixupx.com, vxtwitter.com and
mobile links, with or without query strings, or a bare numeric post ID.
EOF
}

input="" replies=1 max_pages=5 sort="" json=0
while [ $# -gt 0 ]; do
  case "$1" in
    --no-replies) replies=0 ;;
    --max-pages) max_pages="${2:?--max-pages needs a number}"; shift ;;
    --sort) sort="${2:?--sort needs a mode}"; shift ;;
    --json) json=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) input="$1" ;;
  esac
  shift
done

[ -n "$input" ] || { usage >&2; exit 2; }
for bin in curl jq; do
  command -v "$bin" >/dev/null || { echo "claudetweet: '$bin' is required" >&2; exit 1; }
done

if [[ "$input" =~ ^[0-9]+$ ]]; then
  id="$input"
elif [[ "$input" =~ /status(es)?/([0-9]+) ]]; then
  id="${BASH_REMATCH[2]}"
else
  echo "claudetweet: couldn't find a post ID in: $input" >&2
  exit 2
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fetch() {
  curl -sS --retry 2 --max-time 30 -A "claudetweet (+https://github.com/awesamarth/claudetweet)" "$1"
}

# 1) The post plus its thread (parent chain + author's self-thread), in order.
fetch "$API/2/thread/$id" > "$tmp/thread.json"
code="$(jq -r '.code // empty' "$tmp/thread.json" 2>/dev/null || true)"
if [ "$code" != "200" ]; then
  msg="$(jq -r '.message // empty' "$tmp/thread.json" 2>/dev/null || true)"
  echo "claudetweet: FxTwitter returned ${code:-an invalid response}${msg:+ ($msg)} for post $id" >&2
  echo "The post may be deleted, private, age-restricted, or the API may be down." >&2
  exit 1
fi

# 2) Replies from everyone, paginated. Stop on an empty page (the API always
#    returns a cursor, even on the last page).
echo '[]' > "$tmp/replies.json"
if [ "$replies" = 1 ]; then
  cursor=""
  for ((page = 1; page <= max_pages; page++)); do
    qs=""
    [ -n "$sort" ] && qs="ranking_mode=$sort"
    [ -n "$cursor" ] && qs="${qs:+$qs&}cursor=$cursor"
    fetch "$API/2/conversation/$id${qs:+?$qs}" > "$tmp/page.json" || break
    n="$(jq '(.replies // []) | length' "$tmp/page.json" 2>/dev/null || echo 0)"
    [ "$n" -gt 0 ] || break
    jq -s '.[0] + .[1].replies' "$tmp/replies.json" "$tmp/page.json" > "$tmp/merged.json"
    mv "$tmp/merged.json" "$tmp/replies.json"
    cursor="$(jq -r '.cursor.bottom // empty | @uri' "$tmp/page.json")"
    [ -n "$cursor" ] || break
  done
fi

if [ "$json" = 1 ]; then
  jq -n --slurpfile t "$tmp/thread.json" --slurpfile r "$tmp/replies.json" \
    '{thread: ($t[0].thread // [$t[0].status]), replies: $r[0]}'
  exit 0
fi

jq -n -r --slurpfile t "$tmp/thread.json" --slurpfile r "$tmp/replies.json" --arg id "$id" --argjson withReplies "$replies" '
def pad($n): [range($n)] | map("  ") | join("");
def indent($n): split("\n") | map(pad($n) + .) | join("\n");
def quoteblock: split("\n") | map("> " + .) | join("\n");
def when_(s): (.created_timestamp // 0) | strftime("%Y-%m-%d %H:%M UTC");
def who: "\(.author.name // "?") (@\(.author.screen_name // "?"))";
def stats: "likes \(.likes // 0) · reposts \(.reposts // .retweets // 0) · replies \(.replies // 0) · quotes \(.quotes // 0)"
  + (if .views then " · views \(.views)" else "" end);

def media:
  [ (.media.all // [])[]
    | if .type == "photo" then "- photo: \(.url)"
      else "- \(.type) (\(.duration // "?")s): \(.url)" + (if .thumbnail_url then "\n  thumbnail: \(.thumbnail_url)" else "" end)
      end ]
  | if length > 0 then "\n\nMedia:\n" + join("\n") else "" end;

def article:
  if .article then
    "\n\n## Article: \(.article.title)\n\n" + ([.article.content.blocks[]?.text | select(. != "")] | join("\n\n"))
  else "" end;

def poll:
  if .poll then
    "\n\nPoll (\(.poll.total_votes) votes, \(.poll.time_left_en // "")):\n"
    + ([.poll.choices[] | "- \(.label): \(.percentage)% (\(.count))"] | join("\n"))
  else "" end;

def card:
  if .card and (.card.title // "") != "" then
    "\n\nLink card: \(.card.title)" + (if .card.description then " - \(.card.description)" else "" end) + " (\(.card.url))"
  else "" end;

def note:
  if .community_note then "\n\nCommunity note: \(.community_note.text)" else "" end;

def unavailable: "_[post unavailable: \(.reason // "unknown")]_";

def quoted:
  if .quote then
    "\n\n" + (
      if .quote.type == "tombstone" then ("Quoting: " + (.quote | unavailable))
      else ("Quoting \(.quote | who) · \(.quote.url)\n\n\(.quote.text)" + (.quote | media) + (.quote | article))
      end | quoteblock)
  else "" end;

def full:
  if .type == "tombstone" then unavailable
  else
    "**\(who)** · \(when_(.)) · \(.url)\n\n\(.text)"
    + article + poll + card + media + quoted + note
    + "\n\n_\(stats)_"
  end;

def short:
  if .type == "tombstone" then unavailable
  else
    "**@\(.author.screen_name)** (\(.author.name)) · \(when_(.)) · likes \(.likes // 0) · \(.url)\n\(.text)"
    + media + quoted + note
  end;

def tree($reps; $node; $d):
  ("- " + ($node | short | indent(1) | ltrimstr("  ")) | indent($d)),
  ($reps[] | select(.replying_to.status == $node.id) | tree($reps; .; $d + 1));

($t[0]) as $T
| (($T.thread // []) | if length == 0 then [$T.status] else . end) as $thread
| ($thread | map(.id)) as $tids
| (reduce ($r[0][] | select(.id as $i | ($tids | index($i)) | not)) as $x
    ({seen: {}, out: []};
     if .seen[$x.id] then . else .seen[$x.id] = true | .out += [$x] end)
  | .out) as $reps
| ($reps | map(.id)) as $rids
| ($reps | map(select((.replying_to.status // "") as $p | ($rids | index($p)) | not))) as $roots
| "# Post \($id)\n",
  ( if ($thread | length) > 1 then "## Thread (\($thread | length) posts)\n" else "## Post\n" end ),
  ( if ($thread | length) == 1 then ($thread[0] | full) + "\n"
    else ( $thread | to_entries[]
      | "### \(.key + 1)" + (if .value.id == $id then " (linked post)" else "" end) + "\n\n" + (.value | full) + "\n" )
    end ),
  ( if $withReplies == 0 then
      "## Replies\n\n_Skipped (--no-replies)._"
    elif ($reps | length) == 0 then
      "## Replies\n\n_No replies returned._"
    else
      "## Replies (\($reps | length) fetched)\n",
      ( $roots[]
        | (.replying_to.status // "") as $p
        | ($tids | index($p)) as $ti
        | ( if $ti != null and ($thread | length) > 1 then "_(reply to thread post \($ti + 1))_" else empty end ),
          tree($reps; .; 0),
          "" )
    end )
'
