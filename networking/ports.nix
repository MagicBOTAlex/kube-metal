{ pkgs, ... }:
let
  ports =
    [
      
    ];
in
{
  networking.firewall.allowedUDPPorts = ports;
  networking.firewall.allowedTCPPorts = ports;
}
