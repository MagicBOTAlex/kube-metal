# Assembly layer: declares the concrete host and which features it is made of.
# Feature modules are registered as `flake.modules.nixos.<name>` in the files
# next to this one. Legacy modules from the pre-dendritic tree are imported
# here explicitly (configuration.nix pulls in the existing module tree).
{ self, inputs, ... }:
{
  flake.nixosConfigurations.kube-metal = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs self; };

    modules = [
      ../configuration.nix

      inputs.microvm.nixosModules.host
      inputs.home-manager.nixosModules.default
      inputs.nix-index-database.nixosModules.nix-index
      { programs.nix-index-database.comma.enable = true; }

      self.modules.nixos.high-kube
      self.modules.nixos.high-kube-storage
      self.modules.nixos.high-kube-backups
      self.modules.nixos.high-kube-longhorn
    ];
  };
}
