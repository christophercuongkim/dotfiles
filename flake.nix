{
  inputs = {
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    import-tree.url = "github:vic/import-tree";

    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    waybar.url = "github:Alexays/Waybar/master";

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    # Unofficial Linux client for Rex. Pinned to a release tag: the bare
    # reference follows master. No nixpkgs follows: the build needs the newer
    # Rust and Zig in its own pin.
    rex-rune.url = "github:shuv1337/rex-rune/v0.16.4";

    # Rex itself, for a server on this machine. Not in nixpkgs: the vendor's
    # flake pins a prebuilt binary by sha256. Update with `nix flake update rex`.
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; }
      (inputs.import-tree ./modules);
}
