# EC2 Volume Backup & Restore Flow

1. **Attach new volume** to source instance → format (ext4), mount, write data.
2. **Detach** and **create snapshot**.
3. **Create volume from snapshot** in same AZ.
4. **Attach** to target instance → mount → verify data.
5. **Cleanup**: detach, delete volumes and snapshot.