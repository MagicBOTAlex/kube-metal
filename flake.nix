# Dendritic pattern: this file is the only entry point.
# Features below features/ are flake-parts modules auto-imported by import-tree;
# features/host.nix assembles the concrete nixosConfigurations.kube-metal.
{
  inputs = {
    # get pinned version of nixpkgs. update with `nix flake update nixpkgs` or `nix flake update` for all inputs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # top-level configuration (the dendritic pattern)
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    # home manager
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    microvm = {
      url = "github:astro/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    snorre-conf.url = "git+https://git.spoodythe.one/spoody/server-configuration.git";
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        # declares flake.modules.<class> so features can register themselves
        inputs.flake-parts.flakeModules.modules

        # every feature file below features/ is a flake-parts module
        (inputs.import-tree ./features)
      ];
    };
}
