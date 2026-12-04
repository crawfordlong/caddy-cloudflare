# caddy-cloudflare

Caddy with the [Cloudflare DNS plugin](https://github.com/caddy-dns/cloudflare),
built ahead of time so a small server never has to compile it.

An hourly GitHub Actions job (`update.sh`) moves nixpkgs to the newest
nixos-unstable and the plugin to its newest tag. If that changes the Caddy
derivation, it builds it (fixing the plugin hash itself when it goes stale),
pushes the result to Cachix, and only then commits. Every commit on `main` is
therefore already in the cache.

Use: `inputs.caddy-cloudflare.packages.x86_64-linux.caddy`, with the Cachix
cache listed as a substituter.
