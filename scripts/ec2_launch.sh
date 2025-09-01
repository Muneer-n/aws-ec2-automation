#!/usr/bin/env bash
set -euo pipefail

# load env
if [ -f .env ]; then source .env; else echo "[ERR] .env not found. Copy .env.example to .env"; exit 1; fi

: "${AWS_REGION:?}"
: "${AMI_ID:?}"
: "${INSTANCE_TYPE:?}"
: "${KEY_NAME:?}"
: "${SUBNET_ID:?}"
: "${SECURITY_GROUP_ID:?}"

NAME="${TAG_PROJECT:-ec2-automation}-instance"
echo "[+] Launching EC2 instance: $NAME in $AWS_REGION"

INSTANCE_JSON=$(aws ec2 run-instances   --region "$AWS_REGION"   --image-id "$AMI_ID"   --instance-type "$INSTANCE_TYPE"   --key-name "$KEY_NAME"   --subnet-id "$SUBNET_ID"   --security-group-ids "$SECURITY_GROUP_ID"   --tag-specifications "ResourceType=instance,Tags=[
      {Key=Name,Value=$NAME},
      {Key=Owner,Value=${TAG_OWNER:-unknown}},
      {Key=Project,Value=${TAG_PROJECT:-aws-ec2-automation}},
      {Key=Environment,Value=${TAG_ENV:-demo}}
    ]"   --output json)

INSTANCE_ID=$(echo "$INSTANCE_JSON" | jq -r '.Instances[0].InstanceId')
echo "[✓] Instance launched: $INSTANCE_ID"

echo "[+] Waiting for running state..."
aws ec2 wait instance-running --region "$AWS_REGION" --instance-ids "$INSTANCE_ID"

PUBLIC_IP=$(aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$INSTANCE_ID" --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)
echo "[✓] Running. Public IP: $PUBLIC_IP"
echo "INSTANCE_ID=$INSTANCE_ID"
echo "PUBLIC_IP=$PUBLIC_IP"
