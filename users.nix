{ pkgs, ... }: {
  users.users.metal = {
    isNormalUser = true;
    description = "kube-metal";
    extraGroups = [ "networkmanager" "wheel" "docker" "starr" "kubernetes" ];
    packages = with pkgs;
      [
        #  thunderbird
      ];

    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAhiPhFbCi64NduuV794omgS8mctBLXtqxbaEJyUo6lg botalex@DESKTOPSKTOP-ENDVV0V"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIFhTExbc9m4dCK6676wGiA8zPjE0l/9Fz2yf0IKvUvg snorre@archlinux"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGxUPAsPkri0B+xkO3sCHJZfKgAbgPcepP8J4WW4yyLj u0_a167@localhost"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAfQLOKUnOARUAs8X1EL1GRHoCQ0oMun0vzL7Z78yOsM nixos@nixos"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJw1ckvXz78ITeqANrWSkJl6PJo2AMA4myNrRMBAB7xW zhentao2004@gmail.com"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA0K0fj9fJAgBrajHQJWRe0lKkmyjOUAjVn5S5zsVAQL redux@solituboks"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKhcUZbIMX0W27l/FMF5WijpdsJAK329/P008OEAfcyz botmain@nixos"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKyZOZlcQBmqSPxjaGgE2tP+K7LYziqjFUo3EX12rGtf botlap@nixos"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHo3J4vGo2eWzwXU2K6kaom8pmElX+PaAuasH5BWQ9v7 root@nixos"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILB0esg3ABIcYWxvQKlPuwEE6cbhNcWjisfky0wnGirJ root@nixos"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBLSUXsao6rjC3FDtRHhh7z6wqMtA/mqL50e1Dj9a2wE botserver@botserver"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC562Woe/yT/3dNVceN9rKPJQcvgTFzIhJVdVGv7sqn1 baritone@server"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKFmg+pf1BMC0K1wCxxcc/3vovVbfazEQTyZwHlVuVjS root@nixos"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAKGLgFg3vgf+OypPIgW9pJb+m+lbu84N1xUaFEvgpET u0_a219@localhost"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIcy0kVrVojsG5QGAlJoMWVKNAydSz1Uogdc6BcAH8fg vm@ubuntu"
    ];
  };

  users.motd = "Kube-metal for kubernetes on metal";

    users.groups."starr" = { };
      users.users.starr = {
    isNormalUser = true;
    description = "For jellyfin";
    extraGroups = [ "starr" ];
  };
}
