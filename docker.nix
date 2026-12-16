{ config, lib, pkgs, ... }: {
  virtualisation.docker.enable = true;
  hardware.nvidia-container-toolkit = {
    enable = true;
    mount-nvidia-executables = true;
    mount-nvidia-docker-1-directories = true;
    extraArgs = [ "--device-name-strategy=uuid" ];
  };

  environment.systemPackages = with pkgs; [ nvidia-docker (lib.getOutput "tools" config.hardware.nvidia-container-toolkit.package) runc ];
  services.envfs.enable = true;
  # Since NixOS 26.11 dockerd is started with --config-file=<generated>, so
  # /etc/docker/daemon.json is ignored. The nvidia runtime must be declared
  # here or `--runtime=nvidia` / compose `driver: nvidia` fails with
  # "unknown or invalid runtime name: nvidia".
  virtualisation.docker.daemon.settings = {
    features.cdi = true;
    runtimes.nvidia = {
      path = "${lib.getOutput "tools" config.hardware.nvidia-container-toolkit.package}/bin/nvidia-container-runtime";
      args = [ ];
    };
  };

  # nvidia-container-runtime defaults to legacy mode (needs
  # nvidia-container-cli). Force CDI mode, which the toolkit already
  # generates into /var/run/cdi.
  environment.etc."nvidia-container-runtime/config.toml".text = ''
    disable-require = true
    supported-driver-capabilities = "compat32,compute,display,graphics,ngx,utility,video"
    [nvidia-container-cli]
    environment = []
    ldconfig = "@${lib.getExe' pkgs.glibc "ldconfig"}"
    load-kmods = true
    no-cgroups = false
    path = "${lib.getExe' pkgs.libnvidia-container "nvidia-container-cli"}"
    [nvidia-container-runtime]
    mode = "cdi"
    runtimes = ["docker-runc", "runc", "crun"]
    [nvidia-container-runtime-hook]
    path = "${lib.getOutput "tools" config.hardware.nvidia-container-toolkit.package}/bin/nvidia-container-runtime-hook"
    skip-mode-detection = false
    [nvidia-ctk]
    path = "${lib.getExe' config.hardware.nvidia-container-toolkit.package "nvidia-ctk"}"
  '';

  virtualisation.containerd = {
    enable = true;
    settings = {
      plugins = {
        "io.containerd.grpc.v1.cri" = {
          # enable_cdi = true;
          # cdi_spec_dirs = [ "/etc/cdi" "/var/run/cdi" ];
          containerd = {
            # default_runtime_name = "runc";
            runtimes.runc.options = { SystemdCgroup = false; };
            default_runtime_name = "nvidia";
            runtimes = {
              nvidia = {
                privileged_without_host_devices = false;
                runtime_type = "io.containerd.runc.v2";
                options = {
                  BinaryName = "${lib.getOutput "tools" config.hardware.nvidia-container-toolkit.package}/bin/nvidia-container-runtime";
                };
              };
            };
          };
        };
      };
    };
  };

  # Tell the Kubelet to use containerd
  services.kubernetes.kubelet.containerRuntimeEndpoint = "unix:///run/containerd/containerd.sock";
}
