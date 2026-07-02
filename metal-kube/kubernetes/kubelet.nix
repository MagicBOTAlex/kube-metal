{ pkgs, lib, ... }:

{
  systemd.services.kubelet = {
    description = "kubelet: The Kubernetes Node Agent";
    documentation = [ "https://kubernetes.io/docs/home/" ];

    # Unit requirements
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];

    environment = {
      KUBELET_KUBECONFIG_ARGS = "--bootstrap-kubeconfig=/etc/kubernetes/bootstrap-kubelet.conf --kubeconfig=/etc/kubernetes/kubelet.conf";
      KUBELET_CONFIG_ARGS = "--config=/var/lib/kubelet/config.yaml";
      KUBELET_EXTRA_ARGS = "";
    };

    serviceConfig = {
      # Use the kubelet binary from the Nix store
      # writeShellApplication for adding dependencies to kubelet
      ExecStart = lib.getExe (
        pkgs.writeShellApplication {
          runtimeInputs = with pkgs; [
            kubernetes
            mount
            umount
          ];
          name = "kubelet-start";
          text = ''
            kubelet \
            --fail-swap-on=false \
            $KUBELET_KUBECONFIG_ARGS $KUBELET_CONFIG_ARGS $KUBELET_KUBEADM_ARGS $KUBELET_EXTRA_ARGS
          '';
          excludeShellChecks = [ "SC2086" ];
        }
      );

      EnvironmentFile = [
        "-/var/lib/kubelet/kubeadm-flags.env"
      ];

      Restart = "on-failure";
      RestartSec = 10;
    };

    # Systemd 230+ uses StartLimitIntervalSec in the [Unit] section
    unitConfig = {
      StartLimitIntervalSec = 0;
    };

    # Equivalent to [Install] WantedBy
    wantedBy = [ "multi-user.target" ];
  };
}
