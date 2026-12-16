{ ... }:
{
  flake.modules.nixos.high-kube-storage = { lib, ... }: {
    fileSystems."/var/lib/high-kube-storage" = {
      device = "/mnt/disk4/high-kube-storage.img";
      fsType = "ext4";
      options = [ "loop" "defaults" "nofail" ];
      depends = [ "/mnt/disk4" ];
    };
  };
}
