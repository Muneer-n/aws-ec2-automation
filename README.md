# AWS EC2 Automation

Production-style AWS CLI scripts to spin up EC2 instances, perform volume-based backups/restores, and manage an admin IAM user. Mirrors tasks I typically do when bootstrapping infrastructure from scratch.

> **Note:** These scripts are for demo/portfolio use—review and tailor to your account’s security baselines and tagging standards. Never commit secrets.

## Features
- **EC2 Launch** with tags, key pair, subnet, security group.
- **EBS Volume backup/restore** using snapshots and attach/detach flows.
- **IAM Admin user creation** with login profile and optional access keys (for demos).

## Prereqs
- AWS CLI v2 installed and configured (`aws configure`).
- An AWS account with permissions to create EC2/IAM resources.
- A VPC with a subnet and security group.
- A key pair name available in the target region.

## Quickstart
```bash
# copy env template and fill it
cp .env.example .env

# 1) Launch an EC2 instance
bash scripts/ec2_launch.sh

# 2) Create & attach EBS, write data, snapshot, restore to another instance
bash scripts/ebs_volume_backup_restore.sh

# 3) (Demo) Create an IAM admin user (use least privilege in real systems)
bash scripts/iam_admin_user.sh
```

## Structure
```
aws-ec2-automation/
├─ scripts/
│  ├─ ec2_launch.sh
│  ├─ ebs_volume_backup_restore.sh
│  └─ iam_admin_user.sh
├─ docs/
│  ├─ backup_restore_flow.md
│  └─ tags_and_naming.md
├─ .env.example
├─ LICENSE
└─ .gitignore
```

## Cleanup
Be sure to terminate test instances and delete snapshots/volumes when done to avoid costs.