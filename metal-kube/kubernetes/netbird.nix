{pkgs,config,...}: {
  services.netbird = {
    enable = true;
    useRoutingFeatures = "both"; # netbird resource access
  };

  # Fixes not being able to ssh
  systemd.services.${config.services.netbird.clients.default.service.name}.path = [ pkgs.shadow ];
}
