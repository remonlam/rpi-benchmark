#!/bin/bash
# ============================================================
# Raspberry Pi Storage Benchmark Suite
# Supports: USB, SD, NVMe
# Adds: PCIe link-speed detection, temperature logging,
#       progress bars, spinners, color UI, and organized results.
# ============================================================

RESULT_DIR="results_$(date +%Y%m%d_%H%M)"
mkdir -p "$RESULT_DIR"

USB_FILE="usb-test.bin"
SD_FILE="sd-test.bin"
NVME_FILE="/mnt/nvme/nvme-test.bin"   # adjust if needed

# ------------------ COLOR CONSTANTS --------------------------
GREEN="\e[32m"
CYAN="\e[36m"
YELLOW="\e[33m"
RED="\e[31m"
RESET="\e[0m"

# ------------------ SPINNER FUNCTION -------------------------
spin() {
    local pid=$!
    local delay=0.15
    local spinner="/|\\-/"

    while kill -0 "$pid" 2>/dev/null; do
        for i in $(seq 0 3); do
            printf "\r${YELLOW}Running... %c${RESET}" "${spinner:$i:1}"
            sleep $delay
        done
    done
    printf "\r${GREEN}✔ Done!${RESET}\n"
}

# ------------------ PROGRESS BAR ------------------------------
progress_bar() {
    duration=$1
    elapsed=0

    while [ "$elapsed" -lt "$duration" ]; do
        elapsed=$((elapsed + 1))
        percent=$((elapsed * 100 / duration))
        bar=$(printf "%-${percent}s" "#" | tr ' ' '#')
        printf "\r${CYAN}Progress: [%-100s] %d%%${RESET}" "$bar" "$percent"
        sleep 1
    done
    printf "\n"
}

# ------------------ PCIe LINK SPEED CHECK ----------------------
check_pcie() {
    echo -e "${CYAN}=== PCIe Link Information ===${RESET}"

    if command -v lspci >/dev/null 2>&1; then
        LINK=$(lspci -vv | grep -A20 "Non-Volatile memory controller")
        SPEED=$(echo "$LINK" | grep "LnkCap" | awk '{print $5}')
        WIDTH=$(echo "$LINK" | grep "LnkSta" | awk '{print $3}')
        echo -e "${GREEN}Link speed: $SPEED${RESET}"
        echo -e "${GREEN}Link width: $WIDTH${RESET}"
    else
        echo -e "${RED}lspci not installed. Run: sudo apt install pciutils${RESET}"
    fi

    sleep 2
}

# ------------------ TEMP LOGGER -------------------------------
log_temp() {
    echo "Timestamp,TempC" > "$RESULT_DIR/nvme_temp_log.csv"

    for i in $(seq 1 30); do
        TEMP=$(vcgencmd measure_temp | grep -o '[0-9.]*')
        TS=$(date +%s)
        echo "$TS,$TEMP" >> "$RESULT_DIR/nvme_temp_log.csv"
        sleep 1
    done
}

# ------------------ BENCHMARK FUNCTIONS -----------------------

run_usb_seq() {
    echo -e "${CYAN}=== USB Sequential Benchmark ===${RESET}"
    ( fio --name=usb-seq --filename=$USB_FILE \
        --size=1G --bs=1M --rw=readwrite --iodepth=4 \
        --direct=1 --group_reporting > "$RESULT_DIR/usb_seq.txt" ) &
    spin
}

run_usb_rand() {
    echo -e "${CYAN}=== USB Random Benchmark (30s) ===${RESET}"
    ( fio --name=usb-rand --filename=$USB_FILE \
        --size=256M --bs=4k --rw=randrw --rwmixread=70 \
        --iodepth=32 --direct=1 --time_based --runtime=30 \
        > "$RESULT_DIR/usb_rand.txt" ) &
    progress_bar 30
}

run_sd_seq() {
    echo -e "${CYAN}=== SD Sequential Benchmark ===${RESET}"
    ( fio --name=sd-seq --filename=$SD_FILE \
        --size=1G --bs=1M --rw=readwrite --iodepth=4 \
        --direct=1 --group_reporting > "$RESULT_DIR/sd_seq.txt" ) &
    spin
}

run_sd_rand() {
    echo -e "${CYAN}=== SD Random Benchmark (30s) ===${RESET}"
    ( fio --name=sd-rand --filename=$SD_FILE \
        --size=256M --bs=4k --rw=randrw --rwmixread=70 \
        --iodepth=32 --direct=1 --time_based --runtime=30 \
        > "$RESULT_DIR/sd_rand.txt" ) &
    progress_bar 30
}

run_nvme_seq() {
    echo -e "${CYAN}=== NVMe Sequential Benchmark ===${RESET}"
    check_pcie
    ( fio --name=nvme-seq --filename=$NVME_FILE \
        --size=4G --bs=1M --rw=readwrite --iodepth=32 \
        --direct=1 --group_reporting > "$RESULT_DIR/nvme_seq.txt" ) &
    spin
}

run_nvme_rand() {
    echo -e "${CYAN}=== NVMe Random Benchmark (30s) ===${RESET}"
    check_pcie
    ( fio --name=nvme-rand --filename=$NVME_FILE \
        --size=4G --bs=4k --rw=randrw --rwmixread=70 \
        --iodepth=64 --direct=1 --time_based --runtime=30 \
        > "$RESULT_DIR/nvme_rand.txt" ) &
    log_temp &
    progress_bar 30
}

run_nvme_iops() {
    echo -e "${CYAN}=== NVMe Peak IOPS Test (15s) ===${RESET}"
    check_pcie
    ( fio --name=nvme-iops --filename=$NVME_FILE \
        --size=2G --bs=4k --rw=randread \
        --iodepth=128 --direct=1 --numjobs=4 \
        --time_based --runtime=15 > "$RESULT_DIR/nvme_iops.txt" ) &
    progress_bar 15
}

cleanup_files() {
    rm -f $USB_FILE $SD_FILE $NVME_FILE
    echo -e "${GREEN}Temporary benchmark files removed.${RESET}"
}

# ------------------ MENU --------------------------------------

while true; do
    clear
    echo -e "${GREEN}===================================================="
    echo "   Raspberry Pi 5 Storage Benchmark Suite"
    echo -e "====================================================${RESET}"
    echo "Choose a benchmark:"
    echo
    echo "  1) Run ALL (USB + SD + NVMe)"
    echo "  2) USB only – All"
    echo "  3) SD only – All"
    echo "  4) NVMe only – All (Seq + Rand + IOPS)"
    echo
    echo "  5) NVMe – Sequential"
    echo "  6) NVMe – Random (with temp log)"
    echo "  7) NVMe – Peak IOPS"
    echo
    echo "  8) Check PCIe Link Speed"
    echo "  9) Clean temp files"
    echo " 10) Exit"
    echo
    read -rp "Enter choice [1-10]: " choice

    case $choice in
        1) run_usb_seq; run_usb_rand; run_sd_seq; run_sd_rand; run_nvme_seq; run_nvme_rand; run_nvme_iops ;;
        2) run_usb_seq; run_usb_rand ;;
        3) run_sd_seq; run_sd_rand ;;
        4) run_nvme_seq; run_nvme_rand; run_nvme_iops ;;
        5) run_nvme_seq ;;
        6) run_nvme_rand ;;
        7) run_nvme_iops ;;
        8) check_pcie ;;
        9) cleanup_files ;;
        10) echo "Goodbye!"; exit 0 ;;
        *) echo -e "${RED}Invalid selection!${RESET}" ;;
    esac

    echo
    read -rp "Press Enter to return to menu..."
done
