#!/bin/bash

# SSH Key Setup Script for macOS to Ubuntu Server
# This script creates an SSH key pair if it doesn't exist and copies it to a remote Ubuntu server

set -e  # Exit on error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
KEY_TYPE=""
KEY_PATH=""
KEY_COMMENT=""

# Function to print colored messages
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to select key type
select_key_type() {
    echo -e "${BLUE}=== Select SSH Key Type ===${NC}"
    echo "1) ED25519 (recommended, modern, secure)"
    echo "2) RSA 4096 (compatible with older systems, work environments)"
    echo "3) RSA 2048 (maximum compatibility)"
    echo "4) Use existing key"
    echo ""
    read -p "Enter your choice (1-4): " key_choice
    
    case $key_choice in
        1)
            KEY_TYPE="ed25519"
            KEY_PATH="$HOME/.ssh/id_ed25519"
            print_info "Selected: ED25519"
            ;;
        2)
            KEY_TYPE="rsa"
            KEY_PATH="$HOME/.ssh/id_rsa"
            KEY_BITS="4096"
            print_info "Selected: RSA 4096-bit"
            ;;
        3)
            KEY_TYPE="rsa"
            KEY_PATH="$HOME/.ssh/id_rsa"
            KEY_BITS="2048"
            print_info "Selected: RSA 2048-bit"
            ;;
        4)
            print_info "Let's find your existing key..."
            list_existing_keys
            return
            ;;
        *)
            print_error "Invalid choice. Defaulting to RSA 4096."
            KEY_TYPE="rsa"
            KEY_PATH="$HOME/.ssh/id_rsa"
            KEY_BITS="4096"
            ;;
    esac
}

# Function to list existing keys
list_existing_keys() {
    echo ""
    print_info "Looking for existing SSH keys in ~/.ssh/..."
    
    local keys_found=()
    local key_files=("id_rsa" "id_ed25519" "id_ecdsa" "id_dsa")
    
    for key_file in "${key_files[@]}"; do
        if [ -f "$HOME/.ssh/${key_file}" ]; then
            keys_found+=("$HOME/.ssh/${key_file}")
        fi
    done
    
    # Also look for any other id_* files
    while IFS= read -r -d '' key; do
        local basename=$(basename "$key")
        if [[ "$basename" == id_* ]] && [[ "$basename" != *.pub ]]; then
            # Check if not already in array
            if [[ ! " ${keys_found[@]} " =~ " ${key} " ]]; then
                keys_found+=("$key")
            fi
        fi
    done < <(find "$HOME/.ssh" -maxdepth 1 -type f -name "id_*" ! -name "*.pub" -print0 2>/dev/null)
    
    if [ ${#keys_found[@]} -eq 0 ]; then
        print_warning "No existing SSH keys found."
        read -p "Would you like to create a new key? (y/n): " create_new
        if [[ "$create_new" =~ ^[Yy]$ ]]; then
            select_key_type
        else
            print_error "Cannot proceed without an SSH key."
            exit 1
        fi
        return
    fi
    
    echo ""
    print_info "Found ${#keys_found[@]} existing key(s):"
    for i in "${!keys_found[@]}"; do
        local key="${keys_found[$i]}"
        echo "  $((i+1))) $key"
        if [ -f "${key}.pub" ]; then
            echo "      $(head -n1 "${key}.pub" | cut -d' ' -f1-2)"
        fi
    done
    echo "  $((${#keys_found[@]}+1))) Create a new key"
    echo ""
    
    read -p "Select a key to use (1-$((${#keys_found[@]}+1))): " key_selection
    
    if [ "$key_selection" -eq $((${#keys_found[@]}+1)) ] 2>/dev/null; then
        select_key_type
    elif [ "$key_selection" -ge 1 ] 2>/dev/null && [ "$key_selection" -le ${#keys_found[@]} ]; then
        KEY_PATH="${keys_found[$((key_selection-1))]}"
        print_info "Selected: $KEY_PATH"
    else
        print_error "Invalid selection."
        exit 1
    fi
}

# Function to check if key exists
check_key_exists() {
    if [ -f "$KEY_PATH" ]; then
        return 0
    else
        return 1
    fi
}

# Function to create SSH key
create_ssh_key() {
    print_info "Creating new SSH key at $KEY_PATH"
    
    # Prompt for email/comment
    read -p "Enter email or comment for the key (optional): " KEY_COMMENT
    
    if [ "$KEY_TYPE" = "rsa" ]; then
        if [ -n "$KEY_COMMENT" ]; then
            ssh-keygen -t rsa -b "$KEY_BITS" -f "$KEY_PATH" -C "$KEY_COMMENT"
        else
            ssh-keygen -t rsa -b "$KEY_BITS" -f "$KEY_PATH"
        fi
    else
        if [ -n "$KEY_COMMENT" ]; then
            ssh-keygen -t "$KEY_TYPE" -f "$KEY_PATH" -C "$KEY_COMMENT"
        else
            ssh-keygen -t "$KEY_TYPE" -f "$KEY_PATH"
        fi
    fi
    
    print_info "SSH key created successfully!"
}

# Function to check if key is already on remote server
check_key_on_server() {
    local username=$1
    local host=$2
    local pub_key=$(cat "${KEY_PATH}.pub")
    
    print_info "Checking if key already exists on remote server..."
    
    # Try to check authorized_keys on remote server
    if ssh -o BatchMode=yes -o ConnectTimeout=5 "${username}@${host}" \
        "grep -qF '${pub_key}' ~/.ssh/authorized_keys" 2>/dev/null; then
        return 0
    else
        return 1
    fi
}

# Function to copy key to remote server
copy_key_to_server() {
    local username=$1
    local host=$2
    
    print_info "Copying SSH key to ${username}@${host}..."
    
    # Use ssh-copy-id which handles everything nicely
    if command -v ssh-copy-id &> /dev/null; then
        ssh-copy-id -i "$KEY_PATH" "${username}@${host}"
    else
        # Fallback if ssh-copy-id is not available
        cat "${KEY_PATH}.pub" | ssh "${username}@${host}" \
            "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
    fi
    
    print_info "SSH key copied successfully!"
}

# Main script
main() {
    echo "=== SSH Key Setup Script ==="
    echo ""
    
    # Check if .ssh directory exists
    if [ ! -d "$HOME/.ssh" ]; then
        print_info "Creating .ssh directory..."
        mkdir -p "$HOME/.ssh"
        chmod 700 "$HOME/.ssh"
    fi
    
    # Select or detect key type
    select_key_type
    
    # Check if we need to create the key
    if [ ! -f "$KEY_PATH" ]; then
        create_ssh_key
    fi
    
    # Verify key file exists
    if [ ! -f "$KEY_PATH" ] || [ ! -f "${KEY_PATH}.pub" ]; then
        print_error "SSH key files not found!"
        exit 1
    fi
    
    echo ""
    print_info "Public key content:"
    cat "${KEY_PATH}.pub"
    echo ""
    
    # Get remote server details
    read -p "Enter remote username: " REMOTE_USER
    read -p "Enter remote host (IP or hostname): " REMOTE_HOST
    
    if [ -z "$REMOTE_USER" ] || [ -z "$REMOTE_HOST" ]; then
        print_error "Username and host are required!"
        exit 1
    fi
    
    # Check if key already exists on server
    if check_key_on_server "$REMOTE_USER" "$REMOTE_HOST"; then
        print_warning "This key already exists on the remote server!"
        read -p "Do you want to add it again? (y/n): " add_again
        
        if [[ ! "$add_again" =~ ^[Yy]$ ]]; then
            print_info "Skipping key copy. Testing connection..."
            if ssh -o BatchMode=yes -o ConnectTimeout=5 "${REMOTE_USER}@${REMOTE_HOST}" "echo 'Connection successful!'" 2>/dev/null; then
                print_info "SSH connection works! You're all set."
            else
                print_warning "Could not verify passwordless connection."
            fi
            exit 0
        fi
    fi
    
    # Copy key to remote server
    copy_key_to_server "$REMOTE_USER" "$REMOTE_HOST"
    
    # Test the connection
    echo ""
    print_info "Testing SSH connection..."
    if ssh -o BatchMode=yes -o ConnectTimeout=5 "${REMOTE_USER}@${REMOTE_HOST}" "echo 'Connection successful!'" 2>/dev/null; then
        print_info "Success! You can now SSH without a password:"
        echo "    ssh ${REMOTE_USER}@${REMOTE_HOST}"
    else
        print_warning "Connection test failed. You may need to enter your password on first connection."
    fi
    
    echo ""
    print_info "Done!"
}

# Run main function
main