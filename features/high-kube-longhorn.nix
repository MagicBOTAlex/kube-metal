{ ... }:
{
  flake.modules.nixos.high-kube-longhorn =
    { config, pkgs, lib, ... }:
    {
      services.openiscsi = {
        enable = true;
        name = "iqn.2026-12.io.high-kube:${config.networking.hostName}";
      };

      boot.kernelModules = [ "iscsi_tcp" "dm_mod" "ext4" "dm_multipath" ];

      environment.systemPackages = with pkgs; [
        openiscsi
        multipath-tools
        nfs-utils
        util-linux
      ];

      systemd.tmpfiles.rules = [
        "d /usr/bin 0755 root root -"
        "d /usr/sbin 0755 root root -"
        "d /usr/local/bin 0755 root root -"
        "d /usr/local/sbin 0755 root root -"
        "d /sbin 0755 root root -"
        "L+ /usr/bin/iscsiadm - - - - /run/current-system/sw/bin/iscsiadm"
        "L+ /usr/sbin/iscsiadm - - - - /run/current-system/sw/bin/iscsiadm"
        "L+ /usr/local/bin/iscsiadm - - - - /run/current-system/sw/bin/iscsiadm"
        "L+ /usr/local/sbin/iscsiadm - - - - /run/current-system/sw/bin/iscsiadm"
        "L+ /sbin/iscsiadm - - - - /run/current-system/sw/bin/iscsiadm"
        "L+ /usr/bin/iscsid - - - - /run/current-system/sw/bin/iscsid"
        "L+ /usr/sbin/iscsid - - - - /run/current-system/sw/bin/iscsid"
        "L+ /usr/local/bin/iscsid - - - - /run/current-system/sw/bin/iscsid"
        "L+ /usr/local/sbin/iscsid - - - - /run/current-system/sw/bin/iscsid"
        "L+ /sbin/iscsid - - - - /run/current-system/sw/bin/iscsid"
        "L+ /usr/bin/iscsi-iname - - - - /run/current-system/sw/bin/iscsi-iname"
        "L+ /usr/sbin/iscsi-iname - - - - /run/current-system/sw/bin/iscsi-iname"
        "L+ /usr/local/bin/iscsi-iname - - - - /run/current-system/sw/bin/iscsi-iname"
        "L+ /usr/local/sbin/iscsi-iname - - - - /run/current-system/sw/bin/iscsi-iname"
        "L+ /sbin/iscsi-iname - - - - /run/current-system/sw/bin/iscsi-iname"
        "L+ /usr/bin/multipathd - - - - /run/current-system/sw/bin/multipathd"
        "L+ /usr/sbin/multipathd - - - - /run/current-system/sw/bin/multipathd"
        "L+ /usr/local/bin/multipathd - - - - /run/current-system/sw/bin/multipathd"
        "L+ /usr/local/sbin/multipathd - - - - /run/current-system/sw/bin/multipathd"
        "L+ /sbin/multipathd - - - - /run/current-system/sw/bin/multipathd"
      ];

      networking.firewall.allowedTCPPorts = [ 3260 9500 2049 ];
      networking.firewall.allowedTCPPortRanges = [
        { from = 10000; to = 10099; }
      ];

      fileSystems."/var/lib/longhorn" = {
        device = "/mnt/disk4/high-kube-longhorn.img";
        fsType = "ext4";
        options = [ "loop" "defaults" "noatime" "nofail" "x-systemd.device-timeout=10s" ];
        depends = [ "/mnt/disk4" ];
      };
    };
}
