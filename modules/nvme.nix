{ pkgs, lib, config, ... }:

let
  # The IP address of the local network interface on this target server
  # (NVMe-oF targets bind to a specific IP address rather than a subnet range)
  targetIp = "192.168.50.10"; 
  port = "4420"; # Default standard port for NVMe-oF (NVMe/TCP)

  disks = [
    { name = "disk1"; uuid = "964136a0-aac2-498d-8fda-b3f310026c26"; }
    { name = "disk2"; uuid = "fc16759c-24fc-46d6-99fe-865068605f46"; }
    { name = "disk3"; uuid = "8f2c41c0-84bb-40ee-a3f8-b1bbd378d5d7"; }
    { name = "disk4"; uuid = "b7318cf7-e467-40b4-b2bf-9675f128559b"; }
  ];

  # Generate NVMe Target JSON configuration dynamically from the disks list
  nvmetConfig = {
    hosts = [ ];
    ports = [
      {
        addr = {
          adrfam = "ipv4";
          traddr = targetIp;
          trsvcid = port;
          trtype = "tcp";
        };
        portid = 1;
        referrals = [ ];
        subsystems = map (d: "nqn.2026-07.org.nvmexpress:${d.name}") disks;
      }
    ];
    subsystems = map (d: {
      attr = {
        allow_any_host = "1"; # Set to "0" and use allowed_hosts for production ACLs
      };
      namespaces = [
        {
          device = {
            path = "/dev/disk/by-uuid/${d.uuid}";
          };
          nsid = 1;
        }
      ];
      nqn = "nqn.2026-07.org.nvmexpress:${d.name}";
    }) disks;
  };

  configFile = pkgs.writeText "nvmet-config.json" (builtins.toJSON nvmetConfig);

in
{
  # 1. Load the required kernel modules for NVMe Target and TCP transport
  boot.kernelModules = [ "nvmet" "nvmet_tcp" ];

  # 2. System service to restore the NVMe-oF setup on boot
  systemd.services.nvmet = {
    description = "NVMe-over-Fabrics Target Setup";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    path = [ pkgs.nvmetcli ];

    script = ''
      # Clear existing target configurations and restore from JSON definition
      nvmetcli clear || true
      nvmetcli restore ${configFile}
    '';

    execStop = ''
      nvmetcli clear
    '';

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
  };

  # 3. Open the NVMe-oF TCP port in the firewall (default is 4420)
  networking.firewall.allowedTCPPorts = [ 4420 ];

  # Provide nvmetcli in global packages for manual debugging/inspection
  environment.systemPackages = [ pkgs.nvmetcli ];
}
