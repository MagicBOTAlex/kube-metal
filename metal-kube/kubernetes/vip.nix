{ pkgs, lib, inputs, ... }:
let
  patch-py-old = pkgs.writeShellScript "patch-py-wrapped" ''
    ${
      pkgs.python3.withPackages (p: with p; [ requests ])
    }/bin/python3 ./vip-elect.py $@
  '';

  patch-py = pkgs.writeShellApplication {
    runtimeInputs = with pkgs; [
      python3
      etcd
      iptables
    ];
    name = "vip-elect-manager";
    text = ''
      python3 ${inputs.snorre-conf.scripts.vip-elect-py}
    '';
  };
in
{
  networking.nat.enable = true;
  systemd.services."vip-election" = {
    description = "Virtual IP Election handler";
    wantedBy = [ "multi-user.target" ];
    wants = [ "networking-online.target" ];
    after = [ "networking-online.target" ];

    environment = {
      KUBE_VIP = "99.99.99.99";
      NETBIRD_IP = "100.88.9.97";
    };

    serviceConfig = {
      ExecStart = lib.getExe patch-py;
      Restart = "on-failure";
      RestartSec = 10;
      User = "root";
    };
  };
}

