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
          pkgs.sqlite
          pkgs.rsync
          pkgs.gnutar
          pkgs.gzip
          pkgs.findutils
        ]}

        ts=$(date -u +%Y%m%dT%H%M%SZ)
        local_root=/var/lib/high-kube-backups
        remote_root=/mnt/downloads/high-kube-backups

        mkdir -p "$local_root/etcd" "$local_root/gitea-registry"
        mkdir -p "$remote_root/etcd" "$remote_root/gitea-registry"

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

        # Gitea config/data (with SQLite online backup) + registry data.
        stage=$(mktemp -d)
        trap 'rm -rf "$stage"' EXIT
        mkdir -p "$stage/gitea-data" "$stage/registry-data"
        rsync -a /var/lib/high-kube-storage/gitea-config "$stage/"
        rsync -a \
          --exclude 'data/gitea.db*' \
          --exclude 'data/sessions' \
          --exclude 'data/log' \
          --exclude 'data/indexers' \
          /var/lib/high-kube-storage/gitea-data/ "$stage/gitea-data/"
        sqlite3 /var/lib/high-kube-storage/gitea-data/data/gitea.db \
          ".backup '$stage/gitea-data/data/gitea.db'"
        chmod 0600 "$stage/gitea-data/data/gitea.db"
        rsync -a /var/lib/high-kube-storage/registry-data/ "$stage/registry-data/"
        tar -C "$stage" -czf "$local_root/gitea-registry/hk-data-$ts.tar.gz" .
        cp -f "$local_root/gitea-registry/hk-data-$ts.tar.gz" \
          "$remote_root/gitea-registry/hk-data-$ts.tar.gz"

        # Keep the 14 newest backups locally and remotely.
        ls -1t "$local_root/etcd"/etcd-*.db 2>/dev/null | tail -n +15 | xargs -r rm -f
        ls -1t "$remote_root/etcd"/etcd-*.db 2>/dev/null | tail -n +15 | xargs -r rm -f
        ls -1t "$local_root/gitea-registry"/hk-data-*.tar.gz 2>/dev/null | tail -n +15 | xargs -r rm -f
        ls -1t "$remote_root/gitea-registry"/hk-data-*.tar.gz 2>/dev/null | tail -n +15 | xargs -r rm -f
        echo "high-kube backup complete: $ts"
      '';
    in
    {
      systemd.tmpfiles.rules = [
        "d /var/lib/high-kube-backups 0700 root root -"
      ];

      systemd.services.high-kube-backup = {
        description = "Back up etcd, Gitea, and high-kube registry";
        path = with pkgs; [ coreutils etcd sqlite rsync gnutar gzip findutils ];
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
