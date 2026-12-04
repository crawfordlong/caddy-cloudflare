{
  description = "Caddy with the Cloudflare DNS plugin, built ahead of time and cached on Cachix";

  # Follows nixos-unstable. The scheduled job (.github/workflows/build.yml)
  # bumps this lock and the plugin version, fixes the hash, builds, pushes the
  # result to Cachix, and only then commits, so every commit on main is
  # already in the cache.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      pin = builtins.fromJSON (builtins.readFile ./pin.json);
    in
    {
      packages.${system} = {
        caddy = pkgs.caddy.withPlugins { inherit (pin) plugins hash; };
        default = self.packages.${system}.caddy;
      };
    };
}
