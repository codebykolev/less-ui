#!/bin/sh
# Fake vector-search CLI for development and tests (walking skeleton step 5).
# Prints canned JSON to stdout matching the contract in docs/spec.md:
#   {"matches": [{"score": 0.87, "file": "docs/lecture_03.pdf", "page": 14}, ...]}
#
# Behavior knobs via the query argument (last-but-one arg before --json):
#   query contains "invalid"  -> prints garbage, exit 0
#   query contains "fail"     -> exit 1
#   query contains "slow"     -> sleeps 60s (to trigger timeout in tests)
#   anything else             -> prints canned matches

query=""
for arg in "$@"; do
  if [ "$prev" = "--query" ]; then
    query="$arg"
  fi
  prev="$arg"
done

case "$query" in
  *invalid*)
    echo "this is not json"
    ;;
  *fail*)
    echo "search failed" >&2
    exit 1
    ;;
  *slow*)
    sleep 60
    ;;
  *traversal*)
    echo '{"matches": [{"score": 0.99, "file": "../../etc/passwd", "page": 1}]}'
    ;;
  *empty*)
    echo '{"matches": []}'
    ;;
  *)
    echo '{"matches": [
      {"score": 0.87, "file": "docs/lecture_03.pdf", "page": 14},
      {"score": 0.81, "file": "papers/fairness.pdf", "page": 3},
      {"score": 0.72, "file": "docs/lecture_03.pdf", "page": 22}
    ]}'
    ;;
esac
