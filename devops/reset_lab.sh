#!/usr/bin/env bash

VM_WIN="WinServer2025-AD"
VM_LIN="Debian13-Client"
SNAPSHOT_NAME="before_snap"

case "$1" in
"save")
  echo "Creating snapshots of clean OS state..."
  # Both machines are clean and ready for manual configuration during the class
  virsh snapshot-create-as --domain $VM_WIN --name $SNAPSHOT_NAME --description "Clean Windows OS ready for AD config" --disk-only --atomic
  virsh snapshot-create-as --domain $VM_LIN --name $SNAPSHOT_NAME --description "Clean Debian OS ready for join" --disk-only --atomic
  echo "Snapshots created!"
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
*)
  echo "Usage: ./reset_lab.sh [save|restore]"
  ;;
esac