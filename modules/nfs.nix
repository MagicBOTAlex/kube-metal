{ pkgs, ... }:

let
  subnet = "192.168.1.0/24";

  # Define physical disks
  disks = [
    { name = "disk1"; uuid = "964136a0-aac2-498d-8fda-b3f310026c26"; }
    { name = "disk2"; uuid = "fc16759c-24fc-46d6-99fe-865068605f46"; }
    { name = "disk3"; uuid = "8f2c41c0-84bb-40ee-a3f8-b1bbd378d5d7"; }
    { name = "disk4"; uuid = "b7318cf7-e467-40b4-b2bf-9675f128559b"; }
  ];

  # Base physical mounts (/mnt/disk1, /mnt/disk2, ...)
  baseMounts = builtins.listToAttrs (map (d: {
    name = "/mnt/${d.name}";
    value = {
      device = "/dev/disk/by-uuid/${d.uuid}";
      fsType = "ext4";
      options = [ "defaults" "nofail" ];
    };
  }) disks);

  # NFS bind mounts (/export/disk1, /export/disk2, ...)
  bindMounts = builtins.listToAttrs (map (d: {
    name = "/export/${d.name}";
    value = {
      fsType = "ext4";
      device = "/mnt/${d.name}";
      options = [ "bind" "nofail" "x-systemd.requires=/mnt/${d.name}" ];
    };
  }) disks);

  # Dynamic export rules for NFS
  diskExports = map (d: "/export/${d.name} ${subnet}(rw,nohide,no_subtree_check,insecure)") disks;

in
{
  fileSystems = baseMounts // bindMounts;

  services.nfs = {
    # Global NFS daemon options (nfs.conf)
    settings = {
      nfsd = {
        "vers3" = false;
        "vers4" = true;
        "vers4.0" = false;
        "vers4.1" = false;
        "vers4.2" = true;
      };
    };

    # NFS Server export configurations
    server = {
      enable = true;
      exports = ''
        /export ${subnet}(rw,fsid=0,no_subtree_check,crossmnt)
        ${pkgs.lib.concatStringsSep "\n" diskExports}
      '';
    };
  };

  networking.firewall.allowedTCPPorts = [ 2049 ];
}
