#!/usr/bin/env bash
set -euo pipefail

mode=${1:-bios}
case "$mode" in
  bios)
    firmware=bios
    nic_type=Am79C973
    mac=080027240401
    ;;
  uefi)
    firmware=efi
    nic_type=82540EM
    mac=080027240402
    ;;
  *)
    echo "Usage: $0 bios|uefi" >&2
    exit 2
    ;;
esac

name="pxeclient-$mode"
base_dir="$PWD/client-vms"
disk="$base_dir/$name/$name.vdi"
memory_mb=${PXE_CLIENT_RAM_MB:-6144}

if VBoxManage showvminfo "$name" >/dev/null 2>&1 || [ -e "$disk" ]; then
  echo "VM or disk already exists for $name" >&2
  exit 1
fi

mkdir -p "$base_dir"
VBoxManage createvm --name "$name" --ostype Ubuntu_64 \
  --basefolder "$base_dir" --register
VBoxManage modifyvm "$name" \
  --memory "$memory_mb" --cpus 2 --firmware "$firmware" \
  --nic1 intnet --intnet1 pxenet --nictype1 "$nic_type" \
  --macaddress1 "$mac" --cableconnected1 on \
  --boot1 net --boot2 disk --boot3 none --boot4 none
VBoxManage storagectl "$name" --name SATA --add sata --controller IntelAhci
VBoxManage createmedium disk --filename "$disk" --size 25600 --format VDI
VBoxManage storageattach "$name" --storagectl SATA --port 0 --device 0 \
  --type hdd --medium "$disk"