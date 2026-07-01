#!/usr/bin/env bash

VM_WIN="WinServer2025-AD"
VM_LIN="Debian13-Client"
SNAPSHOT_NAME="before_snap"

case "$1" in
"save")
  echo "Preparing to create snapshots..."

  function clean_and_create() {
    local vm=$1
    local snap=$2

    # Verifica se o snapshot existe antes de tentar deletar
    if virsh snapshot-info --domain "$vm" --snapshotname "$snap" >/dev/null 2>&1; then
      echo "Removing old snapshot for $vm..."
      virsh snapshot-delete --domain "$vm" --snapshotname "$snap"
      if [ $? -ne 0 ]; then
        echo "Error: Failed to delete old snapshot for $vm. Aborting."
        return 1
      fi
    fi

    echo "Creating new snapshot for $vm..."
    virsh snapshot-create-as --domain "$vm" --name "$snap" --description "Clean OS state" --atomic
  }

  clean_and_create "$VM_WIN" "$SNAPSHOT_NAME" && clean_and_create "$VM_LIN" "$SNAPSHOT_NAME"

  echo "Snapshots created successfully!"
  ;;
"restore")
  echo "Shutting down machines and reverting to snapshot..."
  virsh destroy $VM_WIN
  virsh destroy $VM_LIN

  virsh snapshot-revert $VM_WIN $SNAPSHOT_NAME
  virsh snapshot-revert $VM_LIN $SNAPSHOT_NAME

  virsh start $VM_WIN
  virsh start $VM_LIN
  echo "Reverted."
  ;;
"delete")
  virsh snapshot-delete $VM_WIN $SNAPSHOT_NAME
  virsh snapshot-delete $VM_LIN $SNAPSHOT_NAME
  echo "Snapshots deleted."
  ;;
*)
  echo "Usage: ./reset_lab.sh [save|restore|delete]"
  ;;
esac

