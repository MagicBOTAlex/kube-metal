{ pkgs, ... }:
{
  imports = [
    ./kubelet.nix
    ./containerd.nix
    ./netbird.nix
    # ./vip.nix
    ./nfs.nix
  ];
  environment.systemPackages = with pkgs; [
    kubernetes
    cri-tools
    argocd
  ];
}
