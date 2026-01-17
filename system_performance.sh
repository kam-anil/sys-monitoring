#!/bin/bash

################################################################################
# System Performance Monitoring Script
# Gathers performance metrics from local and remote systems
################################################################################

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to gather performance metrics
gather_metrics() {
    local hostname=$1
    local is_remote=$2

    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}System: ${hostname}${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"

    if [ "$is_remote" = "true" ]; then
        # Execute commands via SSH
        ssh -o ConnectTimeout=10 -o BatchMode=yes "$hostname" 'bash -s' << 'ENDSSH'
            echo "Timestamp: $(date '+%Y-%m-%d %H:%M:%S')"
            echo ""

            # Uptime
            echo "--- UPTIME ---"
            uptime
            echo ""

            # CPU Information
            echo "--- CPU INFO ---"
            echo "CPU Model: $(grep -m1 'model name' /proc/cpuinfo | cut -d':' -f2 | xargs)"
            echo "CPU Cores: $(nproc)"
            echo "CPU Usage: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)%"
            echo ""

            # Memory Usage
            echo "--- MEMORY USAGE ---"
            free -h | grep -E 'Mem|Swap'
            echo "Memory Usage %: $(free | grep Mem | awk '{printf("%.2f%%", $3/$2 * 100.0)}')"
            echo ""

            # Disk Usage
            echo "--- DISK USAGE ---"
            df -h | grep -vE '^Filesystem|tmpfs|cdrom|loop'
            echo ""

            # Load Average
            echo "--- LOAD AVERAGE ---"
            cat /proc/loadavg
            echo ""

            # Top 5 Processes by CPU
            echo "--- TOP 5 CPU PROCESSES ---"
            ps aux --sort=-%cpu | head -6 | awk '{printf "%-10s %-6s %-6s %s\n", $1, $2, $3, $11}'
            echo ""

            # Top 5 Processes by Memory
            echo "--- TOP 5 MEMORY PROCESSES ---"
            ps aux --sort=-%mem | head -6 | awk '{printf "%-10s %-6s %-6s %s\n", $1, $2, $4, $11}'
            echo ""

            # Network Statistics
            echo "--- NETWORK INTERFACES ---"
            ip -br addr show | grep -v 'lo.*UNKNOWN'
            echo ""

            # I/O Statistics (if iostat is available)
            if command -v iostat &> /dev/null; then
                echo "--- DISK I/O ---"
                iostat -x 1 2 | tail -n +4
                echo ""
            fi
ENDSSH
    else
        # Execute commands locally
        echo "Timestamp: $(date '+%Y-%m-%d %H:%M:%S')"
        echo ""

        # Uptime
        echo "--- UPTIME ---"
        uptime
        echo ""

        # CPU Information
        echo "--- CPU INFO ---"
        echo "CPU Model: $(grep -m1 'model name' /proc/cpuinfo | cut -d':' -f2 | xargs)"
        echo "CPU Cores: $(nproc)"
        echo "CPU Usage: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)%"
        echo ""

        # Memory Usage
        echo "--- MEMORY USAGE ---"
        free -h | grep -E 'Mem|Swap'
        echo "Memory Usage %: $(free | grep Mem | awk '{printf("%.2f%%", $3/$2 * 100.0)}')"
        echo ""

        # Disk Usage
        echo "--- DISK USAGE ---"
        df -h | grep -vE '^Filesystem|tmpfs|cdrom|loop'
        echo ""

        # Load Average
        echo "--- LOAD AVERAGE ---"
        cat /proc/loadavg
        echo ""

        # Top 5 Processes by CPU
        echo "--- TOP 5 CPU PROCESSES ---"
        ps aux --sort=-%cpu | head -6 | awk '{printf "%-10s %-6s %-6s %s\n", $1, $2, $3, $11}'
        echo ""

        # Top 5 Processes by Memory
        echo "--- TOP 5 MEMORY PROCESSES ---"
        ps aux --sort=-%mem | head -6 | awk '{printf "%-10s %-6s %-6s %s\n", $1, $2, $4, $11}'
        echo ""

        # Network Statistics
        echo "--- NETWORK INTERFACES ---"
        ip -br addr show | grep -v 'lo.*UNKNOWN'
        echo ""

        # I/O Statistics (if iostat is available)
        if command -v iostat &> /dev/null; then
            echo "--- DISK I/O ---"
            iostat -x 1 2 | tail -n +4
            echo ""
        fi
    fi

    echo ""
}

# Main script
main() {
    echo -e "${YELLOW}"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║         System Performance Monitoring Script                  ║"
    echo "║         $(date '+%Y-%m-%d %H:%M:%S')                          ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""

    # Gather local system metrics
    echo -e "${YELLOW}[INFO] Gathering local system metrics...${NC}"
    gather_metrics "localhost" "false"

    # Check if remote hosts file exists
    HOSTS_FILE="$HOME/remote_hosts.txt"

    if [ -f "$HOSTS_FILE" ]; then
        echo -e "${YELLOW}[INFO] Found remote hosts file: $HOSTS_FILE${NC}"
        echo -e "${YELLOW}[INFO] Gathering metrics from remote systems...${NC}"
        echo ""

        while IFS= read -r host || [ -n "$host" ]; do
            # Skip empty lines and comments
            [[ -z "$host" || "$host" =~ ^[[:space:]]*# ]] && continue

            echo -e "${YELLOW}[INFO] Connecting to: $host${NC}"
            if gather_metrics "$host" "true" 2>&1; then
                echo -e "${GREEN}[SUCCESS] Metrics gathered from $host${NC}"
            else
                echo -e "${RED}[ERROR] Failed to gather metrics from $host${NC}"
            fi
            echo ""
        done < "$HOSTS_FILE"
    else
        echo -e "${YELLOW}[INFO] No remote hosts file found${NC}"
        echo -e "${YELLOW}[INFO] Create $HOSTS_FILE with one hostname/IP per line to monitor remote systems${NC}"
        echo -e "${YELLOW}[INFO] Example:${NC}"
        echo "  user@server1.example.com"
        echo "  user@192.168.1.100"
        echo "  user@server2.example.com"
        echo ""
    fi

    echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}Monitoring Complete!${NC}"
    echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
}

# Run main function
main "$@"
