# uni-ad-folder-watcher

A Docker container that watches a local folder and automatically moves files to a Samba share using Kerberos authentication. Designed for easy deployment on Synology NAS via Container Manager.

## Project Overview

This container monitors a local folder for new files and automatically moves them to a specified directory on a Samba/CIFS share. It uses Kerberos authentication for secure access to the Samba server and handles ticket renewal automatically.

**Key Features:**
- Automatic Kerberos ticket management and renewal
- Secure Samba share mounting with Kerberos authentication
- Continuous file monitoring and movement
- Configurable polling intervals
- Designed for Synology NAS deployment

## Prerequisites

Before deploying this container, ensure you have:

1. **Synology NAS** with DSM 6.0 or later
2. **Container Manager** (formerly Docker) installed on your Synology NAS
   - Install from Package Center if not already installed
3. **Kerberos keytab file** for your service account
   - The keytab file must be accessible on your Synology filesystem
4. **Network access** to the Samba server from your Synology NAS
5. **Shared folder** on Synology where files to be watched are located

## Quick Start

1. Prepare your keytab file and place it on your Synology filesystem
2. Create a shared folder on Synology for the local watch directory
3. Download the Docker image: `artgolden/uni-ad-folder-watcher`
4. Create and configure the container in Container Manager with:
   - Privileged mode enabled (required for CIFS mounting)
   - Volume mounts for keytab and local watch folder
   - Environment variables configured
5. Start the container and verify it's working

## Detailed Installation Instructions

### Step 1: Prepare the Kerberos Keytab File

1. Obtain or generate a Kerberos keytab file for your service account
2. Place the keytab file on your Synology NAS filesystem (e.g., in a shared folder like `/volume1/docker/uni-ad-folder-watcher/krb5.keytab`)
3. Note the full path to the keytab file - you'll need it when configuring the container

**Security Note:** Ensure the keytab file has appropriate permissions (readable by the container user, not world-readable).

### Step 2: Create Local Folders on Synology

1. Open **File Station** on your Synology NAS
2. Create or identify a shared folder where files to be watched will be placed
   - Example: Create a folder `watch` in your shared folder
   - The container will watch the `incoming` subdirectory by default
3. Note the full path to this folder (e.g., `/volume1/shared/watch`)

### Step 3: Download the Docker Image

1. Open **Container Manager** from the DSM main menu
2. Navigate to the **Registry** tab
3. Search for `artgolden/uni-ad-folder-watcher`
4. Select the image and click **Download**
5. Choose the latest tag (or specific version if needed)
6. Wait for the download to complete

Alternatively, you can pull the image via SSH:
```bash
docker pull artgolden/uni-ad-folder-watcher
```

### Step 4: Create the Container via Container Manager GUI

1. In **Container Manager**, go to the **Image** tab
2. Select the `artgolden/uni-ad-folder-watcher` image
3. Click **Run** to start the container creation wizard

#### General Settings

- **Container Name**: Choose a descriptive name (e.g., `uni-ad-folder-watcher`)
- **Enable auto-restart**: ✅ **Enable** (recommended)
  - This ensures the container restarts automatically if it stops or the NAS reboots

#### Advanced Settings

Click **Advanced Settings** to configure:

##### Volume Tab

Add the following volume mounts:

1. **Keytab File** (Required):
   - **File/Folder**: Browse to your keytab file location (e.g., `/volume1/docker/uni-ad-folder-watcher/krb5.keytab`)
   - **Mount path**: `/secrets/krb5.keytab`
   - **Read only**: ✅ Enable (for security)

2. **Local Watch Folder** (Required):
   - **File/Folder**: Browse to your local watch folder (e.g., `/volume1/shared/watch`)
   - **Mount path**: `/data`
   - **Read only**: ❌ Disable (container needs to move files)

3. **Optional - Custom krb5.conf** (Optional):
   - If you need to override the default Kerberos configuration:
   - **File/Folder**: Path to your custom `krb5.conf`
   - **Mount path**: `/etc/krb5.conf`
   - **Read only**: ✅ Enable

##### Environment Tab

Add the following environment variables (you can copy values from `.env.example`):

**Required Variables:**

- `SAMBA_SERVER`: Your Samba server hostname or IP address
  - Example: `samba.example.com` or `192.168.1.100`

- `SAMBA_SHARE`: The name of the Samba share to mount
  - Example: `fileshare` or `data`

- `KRB5_PRINCIPAL`: Your Kerberos principal in format `username@REALM`
  - Example: `service-account@AD.UNI-MARBURG.DE`

**Optional Variables** (use defaults if not specified):

- `SAMBA_MOUNT`: Mount point inside container (default: `/mnt/samba`)
- `LOCAL_TARGET`: Local folder path inside container (default: `/data`)
- `SAMBA_SUBDIR`: Subdirectory on share for destination (default: `incoming`)
- `LOCAL_SUBDIR`: Subdirectory in local folder to watch (default: `incoming`)
- `KRB5_KEYTAB`: Path to keytab file in container (default: `/secrets/krb5.keytab`)
- `LOOP_INTERVAL`: Polling interval in seconds (default: `60`)

**Example Environment Variables:**
```
SAMBA_SERVER=samba.uni-marburg.de
SAMBA_SHARE=fileshare
KRB5_PRINCIPAL=watcher@AD.UNI-MARBURG.DE
LOCAL_SUBDIR=incoming
SAMBA_SUBDIR=processed
LOOP_INTERVAL=30
```

##### Network Tab

- Use the default **bridge** network (usually sufficient)
- If you need custom network configuration, adjust as needed

##### Execution Command Tab

- Leave empty (uses the default entrypoint from the Dockerfile)

##### Resource Limits Tab (Optional)

- Set CPU and memory limits if desired
- Minimum recommended: 128 MB RAM, 0.1 CPU

#### Enable Privileged Mode (CRITICAL)

⚠️ **IMPORTANT**: The container **must** run in privileged mode to mount CIFS shares.

1. In the container creation wizard, look for **Privileged** or **Advanced Settings**
2. Enable **"Execute container using high privilege"** or **"Use the same network as Docker Host"**
3. If you don't see this option in the GUI, you may need to:
   - Use SSH to create the container with `--privileged` flag, or
   - Enable it in Container Manager settings

**Note**: If privileged mode is not available in your Container Manager version, you may need to use SSH to create the container manually (see Alternative: SSH Method below).

### Step 5: Start and Verify the Container

1. Review all settings in the wizard
2. Click **Apply** or **Done** to create and start the container
3. Go to the **Container** tab in Container Manager
4. Verify the container status shows as **Running**
5. Click on the container name to view logs
6. Check the logs for:
   - `[entrypoint] starting…`
   - `[entrypoint] obtaining Kerberos ticket for...`
   - `[entrypoint] mounting //SERVER/SHARE -> /mnt/samba`
   - `[entrypoint] mount done.`

If you see these messages, the container is working correctly!

## Alternative: SSH Method (If GUI Doesn't Support Privileged Mode)

If your Container Manager GUI doesn't support privileged mode, create the container via SSH:

1. SSH into your Synology NAS
2. Create a `.env` file with your configuration (see `.env.example`)
3. Run:

```bash
docker run -d \
  --name uni-ad-folder-watcher \
  --restart unless-stopped \
  --privileged \
  -v /volume1/docker/uni-ad-folder-watcher/krb5.keytab:/secrets/krb5.keytab:ro \
  -v /volume1/shared/watch:/data \
  --env-file /path/to/.env \
  artgolden/uni-ad-folder-watcher
```

## Configuration Reference

### Environment Variables

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `SAMBA_SERVER` | ✅ Yes | - | Hostname or IP address of the Samba server |
| `SAMBA_SHARE` | ✅ Yes | - | Name of the Samba share to mount |
| `KRB5_PRINCIPAL` | ✅ Yes | - | Kerberos principal (e.g., `user@REALM`) |
| `SAMBA_MOUNT` | ❌ No | `/mnt/samba` | Mount point for Samba share inside container |
| `LOCAL_TARGET` | ❌ No | `/data` | Base path for local watch folder inside container |
| `SAMBA_SUBDIR` | ❌ No | `incoming` | Subdirectory on share where files are moved |
| `LOCAL_SUBDIR` | ❌ No | `incoming` | Subdirectory in local folder to watch |
| `KRB5_KEYTAB` | ❌ No | `/secrets/krb5.keytab` | Path to keytab file inside container |
| `LOOP_INTERVAL` | ❌ No | `60` | Polling interval in seconds |

### Volume Mounts

| Host Path | Container Path | Read-Only | Purpose |
|-----------|----------------|-----------|---------|
| `/path/to/krb5.keytab` | `/secrets/krb5.keytab` | ✅ Yes | Kerberos keytab file |
| `/path/to/watch/folder` | `/data` | ❌ No | Local folder to watch for files |
| `/path/to/custom/krb5.conf` | `/etc/krb5.conf` | ✅ Yes | (Optional) Custom Kerberos config |

### File Structure

The container expects the following structure:

```
/data/                    # LOCAL_TARGET (mounted from Synology)
  └── incoming/          # LOCAL_SUBDIR (watched for files)
      └── file1.txt      # Files placed here will be moved
      └── file2.pdf

/mnt/samba/              # SAMBA_MOUNT (mounted Samba share)
  └── incoming/          # SAMBA_SUBDIR (destination for moved files)
      └── file1.txt      # Files moved here
      └── file2.pdf
```

## Troubleshooting

### Container Won't Start

**Symptoms**: Container exits immediately or shows "Exited" status

**Solutions**:
1. Check container logs: Click on container → **Details** → **Log**
2. Verify all required environment variables are set
3. Ensure the keytab file path is correct and file exists
4. Check that volume mounts are correctly configured

### Kerberos Authentication Fails

**Symptoms**: Logs show `kinit: Cannot find keytab` or authentication errors

**Solutions**:
1. Verify `KRB5_PRINCIPAL` format is correct: `username@REALM`
2. Check that keytab file is mounted correctly and readable
3. Ensure keytab file contains the correct principal
4. Verify keytab file permissions (should be readable by container)
5. Test keytab file manually:
   ```bash
   docker exec -it uni-ad-folder-watcher kinit -kt /secrets/krb5.keytab $KRB5_PRINCIPAL
   ```

### Samba Mount Fails

**Symptoms**: Logs show `mount error` or `mount: permission denied`

**Solutions**:
1. **Most Common**: Ensure container is running in **privileged mode**
2. Verify `SAMBA_SERVER` and `SAMBA_SHARE` are correct
3. Check network connectivity from container to Samba server:
   ```bash
   docker exec -it uni-ad-folder-watcher ping $SAMBA_SERVER
   ```
4. Verify Kerberos ticket is valid:
   ```bash
   docker exec -it uni-ad-folder-watcher klist
   ```
5. Check Samba server is accessible and share exists
6. Verify CIFS version compatibility (container uses `vers=3.0`)

### Files Not Moving

**Symptoms**: Files remain in local folder, no movement logs

**Solutions**:
1. Check that files are in the correct subdirectory (`LOCAL_SUBDIR`)
2. Verify Samba mount is successful (check logs)
3. Check file permissions - ensure container can read source and write destination
4. Verify `SAMBA_SUBDIR` exists on the share (container will create it, but check permissions)
5. Increase log verbosity by checking container logs
6. Verify `LOOP_INTERVAL` is not too long (container polls, doesn't use inotify)

### Permission Denied Errors

**Symptoms**: `Permission denied` when accessing files or directories

**Solutions**:
1. Check volume mount permissions on Synology
2. Ensure local watch folder is writable (container needs to move files)
3. Verify Samba share permissions allow writing to `SAMBA_SUBDIR`
4. Check keytab file is readable (should be mounted as read-only)

### Container Keeps Restarting

**Symptoms**: Container status shows "Restarting" repeatedly

**Solutions**:
1. Check container logs for error messages
2. Verify all required environment variables are set
3. Check for syntax errors in environment variable values
4. Ensure keytab file exists and is accessible
5. Temporarily disable auto-restart to see the actual error

## Monitoring

### View Logs

1. Open **Container Manager** → **Container** tab
2. Click on your container name
3. Go to **Details** → **Log** tab
4. Logs show:
   - Kerberos ticket operations
   - Samba mount status
   - File movement operations

### Check Container Status

```bash
# Via SSH
docker ps | grep uni-ad-folder-watcher

# Check logs
docker logs uni-ad-folder-watcher

# Check if mount is active
docker exec -it uni-ad-folder-watcher mount | grep cifs
```

## Building the Image (For Developers)

If you need to build the image locally:

```bash
docker build -t artgolden/uni-ad-folder-watcher .
docker tag artgolden/uni-ad-folder-watcher artgolden/uni-ad-folder-watcher:latest
docker push artgolden/uni-ad-folder-watcher:latest
```

## References

- [Synology Container Manager Documentation](https://kb.synology.com/en-af/DSM/help/Docker/docker_container?version=6)
- [Synology Docker Guide](https://kb.synology.com/en-global/DSM/help/Docker/docker_desc)
- [Kerberos Documentation](https://web.mit.edu/kerberos/krb5-latest/doc/)
- [CIFS Mount Options](https://www.kernel.org/doc/html/latest/filesystems/cifs.html)

## License

[Specify your license here]

## Support

For issues and questions, please [create an issue](https://github.com/your-repo/issues) or contact the maintainer.

