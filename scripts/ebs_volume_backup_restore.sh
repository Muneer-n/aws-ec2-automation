#!/usr/bin/env bash
set -euo pipefail

if [ -f .env ]; then source .env; else echo "[ERR] .env not found. Copy .env.example to .env"; exit 1; fi

: "${AWS_REGION:?}"
: "${VOLUME_SIZE_GB:?}"
: "${FILESYSTEM:=ext4}"

# Input: SOURCE_INSTANCE_ID TARGET_INSTANCE_ID (optional)
SOURCE_INSTANCE_ID="${SOURCE_INSTANCE_ID:-}"
TARGET_INSTANCE_ID="${TARGET_INSTANCE_ID:-}"
AVAIL_ZONE="${AVAIL_ZONE:-}"  # e.g., eu-central-1a
DEVICE_NAME="${DEVICE_NAME:-/dev/sdf}"

if [ -z "$SOURCE_INSTANCE_ID" ]; then
  read -rp "Enter SOURCE_INSTANCE_ID: " SOURCE_INSTANCE_ID
fi
if [ -z "$TARGET_INSTANCE_ID" ]; then
  read -rp "Enter TARGET_INSTANCE_ID (can be same as source for demo): " TARGET_INSTANCE_ID
fi

echo "[i] Determining AZ for source instance"
if [ -z "$AVAIL_ZONE" ]; then
  AVAIL_ZONE=$(aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$SOURCE_INSTANCE_ID" --query 'Reservations[0].Instances[0].Placement.AvailabilityZone' --output text)
fi
echo "[+] Using AZ: $AVAIL_ZONE"

echo "[+] Creating EBS volume ${VOLUME_SIZE_GB}GiB in $AVAIL_ZONE"
VOL_ID=$(aws ec2 create-volume --region "$AWS_REGION" --availability-zone "$AVAIL_ZONE" --size "$VOLUME_SIZE_GB" --volume-type gp3 --query 'VolumeId' --output text)
echo "[✓] Volume: $VOL_ID"

echo "[+] Waiting for available..."
aws ec2 wait volume-available --region "$AWS_REGION" --volume-ids "$VOL_ID"

echo "[+] Attaching to source instance $SOURCE_INSTANCE_ID at $DEVICE_NAME"
aws ec2 attach-volume --region "$AWS_REGION" --volume-id "$VOL_ID" --instance-id "$SOURCE_INSTANCE_ID" --device "$DEVICE_NAME"
aws ec2 wait volume-in-use --region "$AWS_REGION" --volume-ids "$VOL_ID"
echo "[✓] Attached"

cat <<'EOF'

[Manual on the instance - example]
sudo lsblk
sudo mkfs.ext4 /dev/sdf         # format once
sudo mkdir -p /data
sudo mount /dev/sdf /data
echo "hello-from-source" | sudo tee /data/sample.txt
sudo umount /data

EOF

read -rp "Press Enter once data is written and volume unmounted..." _

echo "[+] Detaching volume from source"
aws ec2 detach-volume --region "$AWS_REGION" --volume-id "$VOL_ID"
aws ec2 wait volume-available --region "$AWS_REGION" --volume-ids "$VOL_ID"

echo "[+] Creating snapshot"
SNAP_ID=$(aws ec2 create-snapshot --region "$AWS_REGION" --volume-id "$VOL_ID" --description "Demo snapshot $(date +%F)" --query 'SnapshotId' --output text)
echo "[✓] Snapshot: $SNAP_ID"

echo "[+] Waiting for snapshot to complete (this may take a bit)"
aws ec2 wait snapshot-completed --region "$AWS_REGION" --snapshot-ids "$SNAP_ID"

echo "[+] Creating new volume from snapshot in $AVAIL_ZONE"
VOL2_ID=$(aws ec2 create-volume --region "$AWS_REGION" --availability-zone "$AVAIL_ZONE" --snapshot-id "$SNAP_ID" --volume-type gp3 --query 'VolumeId' --output text)
aws ec2 wait volume-available --region "$AWS_REGION" --volume-ids "$VOL2_ID"
echo "[✓] New Volume: $VOL2_ID"

echo "[+] Attaching snapshot-based volume to TARGET instance $TARGET_INSTANCE_ID at $DEVICE_NAME"
aws ec2 attach-volume --region "$AWS_REGION" --volume-id "$VOL2_ID" --instance-id "$TARGET_INSTANCE_ID" --device "$DEVICE_NAME"
aws ec2 wait volume-in-use --region "$AWS_REGION" --volume-ids "$VOL2_ID"

cat <<'EOF'

[Manual on the TARGET instance - example]
sudo lsblk
sudo mkdir -p /data
sudo mount /dev/sdf /data
cat /data/sample.txt     # should see "hello-from-source"
sudo umount /data

EOF

echo "[i] Reminder: detach volumes and delete snapshot when finished to avoid costs."
echo "VOL_ORIG=$VOL_ID"
echo "SNAP_ID=$SNAP_ID"
echo "VOL_FROM_SNAP=$VOL2_ID"
