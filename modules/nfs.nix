{ pkgs, ... }:

let
  # Fixed to match the server/client subnet range
  subnet = "192.168.50.0/24";

  disks = [
    { name = "disk1"; uuid = "964136a0-aac2-498d-8fda-b3f310026c26"; }
    { name = "disk2"; uuid = "fc16759c-24fc-46d6-99fe-865068605f46"; }
    { name = "disk3"; uuid = "8f2c41c0-84bb-40ee-a3f8-b1bbd378d5d7"; }
    { name = "disk4"; uuid = "b7318cf7-e467-40b4-b2bf-9675f128559b"; }
  ];

  # Mount physical disks directly
  baseMounts = builtins.listToAttrs (map (d: {
    name = "/mnt/${d.name}";
    value = {
      device = "/dev/disk/by-uuid/${d.uuid}";
      fsType = "ext4";
      options = [ "defaults" "nofail" ];
    };
  }) disks);

  # Export /mnt/diskX directly. 
  # Note: 'anonuid' and 'anongid' can be added if you run into permission issues.
  diskExports = map (d: "/mnt/${d.name} ${subnet}(rw,no_subtree_check,no_root_squash)") disks;

in
{
  # services.nfs = {
  #   settings = {
  #     nfsd = {
  #       "vers3" = false;
  #       "vers4" = true;
  #       "vers4.0" = false;
  #       "vers4.1" = false;
  #       "vers4.2" = true;
  #     };
  #   };
  #
  #   server = {
  #     enable = true;
  #     exports = pkgs.lib.concatStringsSep "\n" diskExports;
  #   };
  # };

  fileSystems = baseMounts // {
  "/mnt/downloads" = {
    device = "192.168.50.82:/downloads";
    fsType = "nfs";
    options = [
      "x-systemd.automount"         # Mounts automatically only on first access
      "noauto"                      # Prevents blocking system boot if network is unreachable
      "x-systemd.idle-timeout=600"  # Unmounts after 10 minutes of inactivity
      "nfsvers=4.2"                 # Enforce modern NFSv4 (faster, single-port 2049)
      "soft"                        # Prevents app freezes if the server goes offline
      "timeo=100"                   # Timeout before retrying (100 = 10s)
    ];
  };
};

  # Required NFS utility tools (mount.nfs, showmount)
  boot.supportedFilesystems = [ "nfs" ];

  networking.firewall.allowedTCPPorts = [ 2049 ];
}
