{ pkgs, lib, config, ... }:

let
  targetIp = "192.168.50.10"; 
  port = "4420";

  disks = [
    { name = "disk1"; uuid = "964136a0-aac2-498d-8fda-b3f310026c26"; }
    { name = "disk2"; uuid = "fc16759c-24fc-46d6-99fe-865068605f46"; }
    { name = "disk3"; uuid = "8f2c41c0-84bb-40ee-a3f8-b1bbd378d5d7"; }
    { name = "disk4"; uuid = "b7318cf7-e467-40b4-b2bf-9675f128559b"; }
  ];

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
        allow_any_host = "1";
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

  # 1. PATCH NVMET-CLI
  patched-nvmet-cli = pkgs.nvmet-cli.overrideAttrs (old: {
    propagatedBuildInputs = (old.propagatedBuildInputs or [ ]) ++ [ pkgs.python3Packages.six ];
    postPatch = (old.postPatch or "") + ''
      # Prevent crash when nvmetcli tries to delete kernel-owned ana_groups
      substituteInPlace nvmet/nvme.py \
        --replace "os.rmdir(self.path)" "try: os.rmdir(self.path)
        except OSError: pass"
    '';
  });

in
{
  boot.kernelModules = [ "nvmet" "nvmet_tcp" ];

  # 2. PLACE CONFIG IN THE DEFAULT EXPECTED LOCATION
  environment.etc."nvmet/config.json".text = builtins.toJSON nvmetConfig;

  systemd.services.nvmet = {
    description = "NVMe-over-Fabrics Target Setup";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    path = [ patched-nvmet-cli ];

    script = ''
      # Run restore without arguments. It will automatically read /etc/nvmet/config.json
      # and it inherently clears old configurations before applying the new one.
      nvmetcli restore
    '';

    postStop = ''
      nvmetcli clear || true
    '';

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
  };

  networking.firewall.allowedTCPPorts = [ 4420 ];

  environment.systemPackages = [ patched-nvmet-cli ];
}
