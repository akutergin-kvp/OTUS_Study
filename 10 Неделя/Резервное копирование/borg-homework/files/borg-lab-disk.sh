#!/usr/bin/env bash
set -euo pipefail

mapfile -t disks < <(
  lsblk -bdnpo NAME,TYPE,SIZE |
    awk '$2 == "disk" && $3 >= 1900000000 && $3 <= 2200000000 {print $1}'
)

if (( ${#disks[@]} != 1 )); then
  echo "Expected exactly one 2 GB lab disk" >&2
  lsblk -o NAME,TYPE,SIZE,FSTYPE,MOUNTPOINTS >&2
  exit 1
fi

disk=${disks[0]}
if [[ $(lsblk -nrpo NAME "$disk" | wc -l) -ne 1 ]]; then
  echo "Unexpected child devices on $disk" >&2
  exit 1
fi

mounted_paths=$(lsblk -nro MOUNTPOINT "$disk" | sed '/^[[:space:]]*$/d')
if [[ -n "$mounted_paths" && "$mounted_paths" != "/var/backup" ]]; then
  echo "The disk is already mounted outside /var/backup" >&2
  exit 1
fi

current_source=$(findmnt -rn -o SOURCE --mountpoint /var/backup || true)
if [[ -n "$current_source" && $(readlink -f "$current_source") != "$disk" ]]; then
  echo "/var/backup is already mounted from a different device" >&2
  exit 1
fi

kind=$(blkid -p -s TYPE -o value "$disk" || true)
label=$(blkid -p -s LABEL -o value "$disk" || true)
signatures=$(wipefs --no-act --noheadings --output TYPE "$disk")
if [[ "$kind" == "ext4" && "$label" == "BORG_LAB" ]]; then
  :
elif [[ -z "$mounted_paths" && -z "$signatures" ]]; then
  mkfs.ext4 -L BORG_LAB "$disk" >&2
  echo "FORMATTED_BORG_LAB_DISK" >&2
else
  echo "Unexpected signature or mount on $disk" >&2
  exit 1
fi

blkid -p -s UUID -o value "$disk"