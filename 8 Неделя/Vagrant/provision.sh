#!/usr/bin/env bash
set -Eeuo pipefail

disks=(/dev/sdc /dev/sdd)
root_source=$(findmnt -n -o SOURCE /)
root_source=${root_source%%\[*}
root_disk=$(lsblk -s -n -r -p -o NAME,TYPE "$root_source" | awk '$2=="disk" {print $1}')
[[ -n "$root_disk" ]] || { echo 'Cannot identify root disk' >&2; exit 1; }
udevadm settle
for i in "${!disks[@]}"; do
  disk=${disks[$i]}
  target="/mnt/disk$((i+1))"
  [[ -b "$disk" && $(lsblk -dn -o TYPE "$disk") == disk ]] || { echo "Missing disk: $disk" >&2; exit 1; }
  if grep -Fxq "$disk" <<< "$root_disk"; then echo "Refusing root disk: $disk" >&2; exit 1; fi
  size=$(blockdev --getsize64 "$disk")
  (( size >= 1000000000 && size <= 1073741824 )) || { echo "Unexpected size: $disk ($size)" >&2; exit 1; }
  [[ $(lsblk -nr -o TYPE "$disk" | wc -l) -eq 1 ]] || { echo "Disk has children: $disk" >&2; exit 1; }
  fs=$(lsblk -dn -o FSTYPE "$disk")
  mounts=$(lsblk -dn -o MOUNTPOINT "$disk")
  [[ -z "$mounts" || "$mounts" == "$target" ]] || { echo "Unexpected mount: $disk" >&2; exit 1; }
  if [[ -z "$fs" ]]; then
    [[ -z $(wipefs -n --noheadings -o TYPE "$disk") ]] || { echo "Unexpected signature: $disk" >&2; exit 1; }
  else
    [[ "$fs" == ext4 && $(blkid -s LABEL -o value "$disk") == "disk$((i+1))" ]] || { echo "Unexpected filesystem: $disk" >&2; exit 1; }
  fi
done

for i in "${!disks[@]}"; do
  disk=${disks[$i]}
  label="disk$((i+1))"
  target="/mnt/$label"
  if [[ -z $(lsblk -dn -o FSTYPE "$disk") ]]; then
    mkfs.ext4 -L "$label" "$disk"
  fi
  uuid=$(blkid -s UUID -o value "$disk")
  [[ -n "$uuid" ]]
  mkdir -p "$target"
  entry="UUID=$uuid $target ext4 defaults 0 2"
  if awk -v t="$target" '$1 !~ /^#/ && $2==t {found=1} END {exit !found}' /etc/fstab; then
    grep -Fxq "$entry" /etc/fstab || { echo "Conflicting fstab entry: $target" >&2; exit 1; }
  else
    printf '%s\n' "$entry" >> /etc/fstab
  fi
  if ! mountpoint -q "$target"; then mount "$target"; fi
  [[ $(findmnt -n -o UUID --mountpoint "$target") == "$uuid" ]] || { echo "Wrong mount: $target" >&2; exit 1; }
done
systemctl daemon-reload
findmnt --verify
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y nginx
systemctl enable --now nginx
printf '%s\n' '<h1>Vagrant: port forwarding works</h1>' > /var/www/html/index.html
