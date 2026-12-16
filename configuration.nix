# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config
, pkgs
, lib
, inputs
, ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./aliases.nix
    ./modules/drivers/nvidia.nix
    ./modules/drivers/amdcpu.nix
    # ./modules/k8s.nix
    # ./modules/oscd.nix

    ./modules/python.nix
    ./programs.nix
    # ./modules/nodejs.nix

    ./modules/fishShell.nix
    ./modules/pigs.nix
    # uncomment when internet
    # ./modules/libreTranslate.nix

    ./users.nix
    # ./networking/caddy.nix
    # ./modules/buildCache.nix

    ./modules/nfs.nix
    ./modules/ollama.nix
    ./modules/github-runners.nix
    # ./modules/nvme.nix

    # ./metal-kube/kubernetes/kubernetes.nix
    ./networking/direct_botserver_network.nix
    ./docker.nix

    # ./vms/kube-vm
    # ./vms/kube-vm2
    # ./vms/kube-daddy
    # ./networking/wireguard-kube.nix

    # ./modules/de.nix
    # ./modules/displayOff.nix
    ./modules/wg-countr.nix
  ];

  nix.settings = {
    # download-attempts = 1;
    # connect-timeout = 1;
    substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
      "https://cache.nixos-cuda.org"
      # "https://cache.deprived.dev"
    ];
    trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      # "cache.deprived.dev:B5o97KpSrgbN7OxZCLu0LQYxg+Bj0pB1WiKY5n0HfLY="
    ];
  };

  networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];

  # Manage main NIC and direct USB link declaratively (and provide
  # /run/systemd/resolve/resolv.conf expected by kubelet).
  networking.useNetworkd = true;
  networking.useDHCP = false;
  systemd.network.enable = true;
  services.resolved.enable = true;
  systemd.network.networks."10-enp9s0" = {
    matchConfig.Name = "enp9s0";
    networkConfig.DHCP = "ipv4";
    dhcpV4Config.UseRoutes = true;
  };

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.timeout = 2;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.kernelParams = [ "nomodeset" ];


  networking.hostName = "kube-metal"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  environment.variables.EDITOR = "nvim";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  # networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Europe/Copenhagen";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_DK.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "da_DK.UTF-8";
    LC_IDENTIFICATION = "da_DK.UTF-8";
    LC_MEASUREMENT = "da_DK.UTF-8";
    LC_MONETARY = "da_DK.UTF-8";
    LC_NAME = "da_DK.UTF-8";
    LC_NUMERIC = "da_DK.UTF-8";
    LC_PAPER = "da_DK.UTF-8";
    LC_TELEPHONE = "da_DK.UTF-8";
    LC_TIME = "da_DK.UTF-8";
  };

  # dont worry about it
  nix = {
    channel.enable = false;
    registry = lib.mapAttrs (_: flake: { inherit flake; }) inputs;
    nixPath = lib.mapAttrsToList (n: _: "${n}=flake:${n}") inputs;
    settings = {
      nix-path = lib.mapAttrsToList (n: _: "${n}=flake:${n}") inputs;
      flake-registry = ""; # optional, ensures flakes are truly self-contained
      experimental-features = [
        "nix-command"
        "flakes"
        "pipe-operators"
      ];
    };
  };

  services.openssh = {
    enable = true;
  };

  # Guard: a container leaking PIDs must never be able to starve the
  # host of the ability to fork (see: ubuntu-vm zombies, Nov 2026).
  systemd.services.sshd.serviceConfig.LimitNPROC = 1000000;
  systemd.settings.Manager.DefaultLimitNPROC = 1000000;
  boot.kernel.sysctl."kernel.threads-max" = 500000;

  programs.neovim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
  };

  home-manager = {
    extraSpecialArgs = { inherit inputs; };
    users = {
      "metal" = import ./home.nix;
    };
  };

  # Root uses the exact same module
  home-manager.users.root =
    { pkgs, ... }:
    {
      home.stateVersion = "24.05";
      imports = [ ./modules/nvim.nix ];
    };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "dk";
    variant = "";
  };

  # Configure console keymap
  console.keyMap = "dk-latin1";

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  programs.git = {
    enable = true;
    config = {
      user = {
        name = "MagicBOTAlex";
        email = "zhentao2004@gmail.com";
      };
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  #   services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?

}
