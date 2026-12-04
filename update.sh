#!/usr/bin/env bash
# Run hourly by .github/workflows/build.yml (and by hand if wanted).
# 1. Move nixpkgs to the newest nixos-unstable and the plugin to its newest tag.
# 2. If the Caddy derivation did not change, make sure it is built (so it is
#    in the cache) and stop without committing.
# 3. Build; if the fixed hash is stale, take the correct one from the error and
#    build again. The workflow pushes what was built to Cachix and commits.
set -euo pipefail

nix flake update nixpkgs

tag=$(gh api 'repos/caddy-dns/cloudflare/tags?per_page=100' --jq '.[].name' \
  | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)
jq --arg p "github.com/caddy-dns/cloudflare@$tag" '.plugins = [ $p ]' pin.json > pin.json.new
mv pin.json.new pin.json

drv=$(nix eval --raw .#caddy.drvPath)
if [ "$drv" = "$(cat built-drv 2>/dev/null || true)" ]; then
  echo "unchanged: $drv"
  git checkout -- flake.lock pin.json
  # Still realise it: a no-op download when the cache has it, and a build
  # (which the workflow then pushes) when it does not, e.g. a new cache.
  nix build --no-link .#caddy
  exit 0
fi

if ! out=$(nix build --no-link --print-out-paths .#caddy 2>&1); then
  got=$(printf '%s\n' "$out" | sed -n 's/^ *got: *\(sha256-[A-Za-z0-9+/=]*\).*/\1/p' | head -1)
  if [ -z "$got" ]; then
    printf '%s\n' "$out" >&2
    exit 1
  fi
  echo "hash was stale, now $got"
  jq --arg h "$got" '.hash = $h' pin.json > pin.json.new
  mv pin.json.new pin.json
  out=$(nix build --no-link --print-out-paths .#caddy)
fi

nix eval --raw .#caddy.drvPath > built-drv
echo "built $out"
