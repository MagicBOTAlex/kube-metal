{ ... }:
{
  flake.modules.nixos.high-kube-backups =
    { pkgs, lib, ... }:
    let
      backupScript = pkgs.writeShellScript "high-kube-backup" ''
        set -euo pipefail
        umask 077
        export PATH=${lib.makeBinPath [
          pkgs.coreutils
          pkgs.etcd
          pkgs.kubernetes
          pkgs.gzip
          pkgs.findutils
        ]}

        ts=$(date -u +%Y%m%dT%H%M%SZ)
        local_root=/var/lib/high-kube-backups
        remote_root=/mnt/downloads/high-kube-backups

        mkdir -p "$local_root/etcd" "$local_root/gitea" "$local_root/registry"
        mkdir -p "$remote_root/etcd" "$remote_root/gitea" "$remote_root/registry"

        # Consistent etcd snapshot (local + off-node copy on botserver NFS).
        tmp_etcd="$local_root/etcd/.etcd-$ts.db.tmp"
        etcdctl \
          --endpoints=https://127.0.0.1:2379 \
          --cacert=/etc/kubernetes/pki/etcd/ca.crt \
          --cert=/etc/kubernetes/pki/etcd/healthcheck-client.crt \
          --key=/etc/kubernetes/pki/etcd/healthcheck-client.key \
          --dial-timeout=10s \
          --command-timeout=5m \
          snapshot save "$tmp_etcd"
        chmod 0600 "$tmp_etcd"
        mv -f "$tmp_etcd" "$local_root/etcd/etcd-$ts.db"
        cp -f "$local_root/etcd/etcd-$ts.db" "$remote_root/etcd/etcd-$ts.db"

        # Gitea dump (consistent SQLite DB + repositories + config) streamed
        # from the running Longhorn-backed pod.
        gitea_pod=$(kubectl -n high-kube get pods -l app.kubernetes.io/name=hk-gitea \
          --field-selector=status.phase=Running \
          -o jsonpath='{.items[0].metadata.name}')
        if [ -z "$gitea_pod" ]; then
          echo "high-kube backup: gitea pod not running" >&2
          exit 1
        fi
        tmp_gitea="$local_root/gitea/.gitea-dump-$ts.tar.gz.tmp"
        kubectl -n high-kube exec "$gitea_pod" -- \
          /usr/local/bin/gitea dump -c /etc/gitea/app.ini --type tar.gz --file - \
          > "$tmp_gitea"
        gzip -t "$tmp_gitea"
        chmod 0600 "$tmp_gitea"
        mv -f "$tmp_gitea" "$local_root/gitea/gitea-dump-$ts.tar.gz"
        cp -f "$local_root/gitea/gitea-dump-$ts.tar.gz" \
          "$remote_root/gitea/gitea-dump-$ts.tar.gz"

        # Registry data streamed from the running Longhorn-backed pod.
        registry_pod=$(kubectl -n high-kube get pods -l app.kubernetes.io/name=hk-registry \
          --field-selector=status.phase=Running \
          -o jsonpath='{.items[0].metadata.name}')
        if [ -z "$registry_pod" ]; then
          echo "high-kube backup: registry pod not running" >&2
          exit 1
        fi
        tmp_registry="$local_root/registry/.registry-$ts.tar.gz.tmp"
        kubectl -n high-kube exec "$registry_pod" -- \
          tar -C /var/lib/registry -czf - . > "$tmp_registry"
        gzip -t "$tmp_registry"
        chmod 0600 "$tmp_registry"
        mv -f "$tmp_registry" "$local_root/registry/registry-$ts.tar.gz"
        cp -f "$local_root/registry/registry-$ts.tar.gz" \
          "$remote_root/registry/registry-$ts.tar.gz"

        # Keep the 14 newest backups per data set locally and remotely.
        for pattern in \
          "$local_root/etcd/etcd-*.db" \
          "$remote_root/etcd/etcd-*.db" \
          "$local_root/gitea/gitea-dump-*.tar.gz" \
          "$remote_root/gitea/gitea-dump-*.tar.gz" \
          "$local_root/registry/registry-*.tar.gz" \
          "$remote_root/registry/registry-*.tar.gz"; do
          ls -1t $pattern 2>/dev/null | tail -n +15 | xargs -r rm -f
        done
        echo "high-kube Longhorn backup complete: $ts"
      '';
    in
    {
      systemd.tmpfiles.rules = [
        "d /var/lib/high-kube-backups 0700 root root -"
      ];

      systemd.services.high-kube-backup = {
        description = "Back up etcd, Gitea, and high-kube registry";
        environment = {
          KUBECONFIG = "/etc/kubernetes/admin.conf";
        };
        path = with pkgs; [ coreutils etcd kubernetes gzip findutils ];
        serviceConfig = {
          Type = "oneshot";
          User = "root";
          Group = "root";
          UMask = "0077";
          ExecStart = "${backupScript}";
        };
      };

      systemd.timers.high-kube-backup = {
        description = "Daily high-kube etcd/Gitea/registry backup";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "*-*-* 02:30:00";
          Persistent = true;
          RandomizedDelaySec = 300;
        };
      };
    };
}
