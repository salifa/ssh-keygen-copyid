# SSH Key Setup Script

A user-friendly interactive Bash script for macOS that simplifies SSH key generation and deployment to remote servers (Ubuntu/Linux).

## Features

- **Interactive Key Selection**: Choose between ED25519, RSA 4096-bit, or RSA 2048-bit keys
- **Existing Key Detection**: Automatically finds and lists existing SSH keys
- **Smart Key Management**: Detects if a key already exists on the remote server
- **Color-Coded Output**: Easy-to-read status messages with color coding
- **Automatic Setup**: Creates `.ssh` directory with proper permissions if needed
- **Connection Testing**: Verifies passwordless SSH connection after setup
- **Error Handling**: Exits gracefully on errors with helpful messages

## Requirements

- macOS (script designed for macOS to Ubuntu/Linux server setup)
- Bash shell
- SSH client (pre-installed on macOS)
- `ssh-copy-id` (usually available on macOS)

## Installation

1. Clone or download this repository:
   ```bash
   git clone https://github.com/yourusername/ssh-keygen-copyid.git
   cd ssh-keygen-copyid
   ```

2. Make the script executable:
   ```bash
   chmod +x ssh_key_setup.sh
   ```

## Usage

Run the script:
```bash
./ssh_key_setup.sh
```

The script will guide you through the following steps:

1. **Select SSH Key Type**:
   - ED25519 (recommended, modern, secure)
   - RSA 4096-bit (compatible with older systems, work environments)
   - RSA 2048-bit (maximum compatibility)
   - Use existing key

2. **Key Creation** (if needed):
   - Optionally add an email or comment to the key
   - Set a passphrase (recommended for security)

3. **Remote Server Setup**:
   - Enter remote username
   - Enter remote host (IP address or hostname)
   - Script copies your public key to the server

4. **Connection Test**:
   - Automatically tests passwordless SSH connection

## SSH Key Types

### ED25519 (Recommended)
- Modern elliptic curve algorithm
- Smaller key size with equivalent security
- Fast and secure
- **Location**: `~/.ssh/id_ed25519`

### RSA 4096-bit
- Widely compatible
- Recommended for work environments
- Larger key size for added security
- **Location**: `~/.ssh/id_rsa`

### RSA 2048-bit
- Maximum compatibility with older systems
- Still considered secure
- **Location**: `~/.ssh/id_rsa`

## Example Output

```
=== SSH Key Setup Script ===

=== Select SSH Key Type ===
1) ED25519 (recommended, modern, secure)
2) RSA 4096 (compatible with older systems, work environments)
3) RSA 2048 (maximum compatibility)
4) Use existing key

Enter your choice (1-4): 1
[INFO] Selected: ED25519
[INFO] Creating new SSH key at /Users/username/.ssh/id_ed25519
Enter email or comment for the key (optional): user@example.com
[INFO] SSH key created successfully!
[INFO] Public key content:
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExampleKeyContent user@example.com

Enter remote username: ubuntu
Enter remote host (IP or hostname): 192.168.1.100
[INFO] Copying SSH key to ubuntu@192.168.1.100...
[INFO] SSH key copied successfully!
[INFO] Testing SSH connection...
[INFO] Success! You can now SSH without a password:
    ssh ubuntu@192.168.1.100
[INFO] Done!
```

## Security Best Practices

1. **Always use a passphrase** for your SSH keys
2. **Use ED25519** keys when possible for better security
3. **Keep your private key secure** - never share it
4. **Regularly rotate keys** in sensitive environments
5. **Use different keys** for different servers/purposes

## Troubleshooting

### "Permission denied" error
- Ensure the remote server allows SSH key authentication
- Check that `PubkeyAuthentication yes` is set in `/etc/ssh/sshd_config` on the remote server

### Key already exists on server
- The script will detect this and ask if you want to add it again
- You can skip and test the existing connection

### ssh-copy-id not found
- The script includes a fallback method
- Install with: `brew install ssh-copy-id`

### Connection test fails
- You may need to enter your password on the first connection
- Check firewall settings on both machines
- Verify the remote host address is correct

## What This Script Does

1. Creates `~/.ssh` directory with proper permissions (700) if it doesn't exist
2. Helps you select or create an SSH key pair
3. Displays your public key
4. Checks if the key already exists on the remote server
5. Copies your public key to the remote server's `~/.ssh/authorized_keys`
6. Sets correct permissions on the remote server (700 for `.ssh`, 600 for `authorized_keys`)
7. Tests the passwordless connection

## File Locations

- **Private key**: `~/.ssh/id_ed25519` or `~/.ssh/id_rsa`
- **Public key**: `~/.ssh/id_ed25519.pub` or `~/.ssh/id_rsa.pub`
- **Remote**: `~/.ssh/authorized_keys` on the server

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is open source and available under the MIT License.

## Author

Created to simplify SSH key setup for macOS users connecting to Ubuntu/Linux servers.

## Acknowledgments

- Uses standard SSH tools: `ssh-keygen`, `ssh-copy-id`, and `ssh`
- Inspired by the need for a simpler SSH setup process
