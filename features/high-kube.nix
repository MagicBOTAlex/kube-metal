{ ... }:
{
  flake.modules.nixos.high-kube =
    { config, lib, pkgs, ... }:
    let
      # Per-host values substituted by the high-kube bare-metal provisioning slice.
      role = "server"; # "server" or "agent"
      nodeName = "kube-metal";
      nodeIp = "192.168.50.59";
      extraKubeletArgs = "";
      kubeContainerdSocket = "/run/high-kube-containerd/containerd.sock";
    
      nvidiaEnabled = (config.hardware.nvidia-container-toolkit.enable or false);
      nvidiaRuntime = lib.optionalString nvidiaEnabled ''
        [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.nvidia]
          runtime_type = "io.containerd.runc.v2"
    
          [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.nvidia.options]
            BinaryName = "${lib.getOutput "tools" config.hardware.nvidia-container-toolkit.package}/bin/nvidia-container-runtime"
      '';
    in
    {
      environment.systemPackages = with pkgs; [
        kubernetes
        cri-tools
        cni-plugins
        kubernetes-helm
      ];
    
      boot.kernelModules = [ "overlay" "br_netfilter" "nf_conntrack" ];
      boot.kernel.sysctl = {
        "net.bridge.bridge-nf-call-iptables" = 1;
        "net.bridge.bridge-nf-call-ip6tables" = 1;
        "net.ipv4.ip_forward" = 1;
      };
    
      # Cilium installs its CNI binary into /opt/cni/bin and writes its conflist
      # under /etc/cni/net.d. These directories must be writable on the host.
      systemd.tmpfiles.rules = [
        "d /opt/cni/bin 0755 root root -"
        "d /etc/cni/net.d 0755 root root -"
      ];
    
      # Separate containerd instance used only by Kubernetes. Docker keeps its
      # own runtime/containerd socket untouched so existing containers survive.
      environment.etc."high-kube-containerd/config.toml" = {
        mode = "0644";
        text = ''
          version = 4
          root = "/var/lib/high-kube-containerd"
          state = "/run/high-kube-containerd"
          imports = []

          [plugins.'io.containerd.server.v1.grpc']
            address = "${kubeContainerdSocket}"

          [plugins.'io.containerd.server.v1.ttrpc']
            address = "${kubeContainerdSocket}.ttrpc"
    
          [plugins.'io.containerd.cri.v1.images'.registry]
            config_path = "/etc/high-kube-containerd/certs.d"
    
          [plugins.'io.containerd.cri.v1.runtime']
            cdi_spec_dirs = [ "/etc/cdi", "/var/run/cdi" ]
    
          [plugins.'io.containerd.cri.v1.runtime'.containerd]
            default_runtime_name = "runc"
    
            [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc]
              runtime_type = "io.containerd.runc.v2"
    
              [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc.options]
                SystemdCgroup = true
    
          ${nvidiaRuntime}
    
          [plugins.'io.containerd.cri.v1.runtime'.cni]
            bin_dirs = [ "/opt/cni/bin" ]
            conf_dir = "/etc/cni/net.d"
        '';
      };
    
      # High-kube in-cluster registry (NodePort on kube-metal, plain HTTP on LAN).
      environment.etc."high-kube-containerd/certs.d/192.168.50.59:30500/hosts.toml".text = ''
        server = "http://192.168.50.59:30500"

        [host."http://192.168.50.59:30500"]
          capabilities = ["pull", "resolve", "push"]
          skip_verify = true
      '';
    
      systemd.services.high-kube-containerd = {
        description = "containerd for high-kube Kubernetes (isolated from Docker)";
        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];
        after = [ "network-online.target" "local-fs.target" ];
        path = with pkgs; [ iptables iproute2 util-linux runc ];
        serviceConfig = {
          ExecStart = "${pkgs.containerd}/bin/containerd --config /etc/high-kube-containerd/config.toml";
          Restart = "always";
          RestartSec = 5;
          Delegate = "yes";
          KillMode = "process";
          LimitNOFILE = 1048576;
          StateDirectory = "high-kube-containerd";
          StateDirectoryMode = "0755";
          RuntimeDirectory = "high-kube-containerd";
          RuntimeDirectoryMode = "0755";
        };
      };
    
      systemd.services.kubelet = {
        description = "kubelet for high-kube Kubernetes";
        wantedBy = [ "multi-user.target" ];
        wants = [ "high-kube-containerd.service" "network-online.target" ];
        after = [ "high-kube-containerd.service" "network-online.target" "local-fs.target" ];
        path = with pkgs; [ iptables iproute2 util-linux procps psmisc ethtool socat mount umount ];
        unitConfig = {
          ConditionPathExists = "/etc/kubernetes";
          StartLimitIntervalSec = 0;
        };
        serviceConfig = {
          ExecStart = "${pkgs.kubernetes}/bin/kubelet --bootstrap-kubeconfig=/etc/kubernetes/bootstrap-kubelet.conf --kubeconfig=/etc/kubernetes/kubelet.conf --config=/var/lib/kubelet/config.yaml --container-runtime-endpoint=unix://${kubeContainerdSocket} --hostname-override=${nodeName} --node-ip=${nodeIp} --fail-swap-on=false --eviction-hard=memory.available<100Mi,nodefs.available<20Gi,imagefs.available<20Gi ${extraKubeletArgs}";
          Restart = "always";
          RestartSec = 10;
          Delegate = "yes";
          KillMode = "process";
          LimitNOFILE = 1048576;
        };
      };
    
      networking.firewall = {
        allowedTCPPorts = [
          6443   # kube-apiserver
          2379   # etcd client
          2380   # etcd peer
          10250  # kubelet
          10257  # controller-manager (if exposed)
          10259  # scheduler (if exposed)
          4240   # Cilium health
          9100   # node-exporter later
          10248
          10249
          10256
        ];
        allowedUDPPorts = [ 8472 7946 ];
        trustedInterfaces = [ "lxc+" "cilium_host" "cilium_net" "cilium_vxlan" "cni0" "flannel.1" ];
      };
    };
}
