#!/bin/bash
# ============================================================
# Raspberry Pi Storage Benchmark Menu + Progress Bars
# Tests USB + SD Card with FIO (Sequential & Random)
# ============================================================

RESULT_DIR="results_$(date +%Y%m%d_%H%M)"
mkdir -p "$RESULT_DIR"

USB_FILE="usb-test.bin"
SD_FILE="sd-test.bin"

# --- Color helpers -----------------------------------------------------

GREEN="\e[32m"
CYAN="\e[36m"
YELLOW="\e[33m"
RED="\e[31m"
RESET="\e[0m"

# --- Spinner for progress ----------------------------------------------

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

# --- Progress bar (timer-based) ----------------------------------------

progress_bar() {
    duration=$1
    already=0

    while [ "$already" -lt "$duration" ]; do
        already=$((already + 1))
        percent=$((already * 100 / duration))
        bar=$(printf "%-${percent}s" "#" | tr ' ' '#')
        printf "\r${CYAN}Progress: [%-100s] %d%%${RESET}" "$bar" "$percent"
        sleep 1
    done
    printf "\n"
}

# --- Benchmark Functions ------------------------------------------------

run_usb_seq() {
    echo -e "${CYAN}=== USB Sequential Benchmark ===${RESET}"
    ( fio --name=usb-seq --filename=$USB_FILE \
        --size=1G --bs=1M --rw=readwrite \
        --iodepth=4 --direct=1 --group_reporting \
        > "$RESULT_DIR/usb_seq.txt" ) &
    spin
}

run_usb_rand() {
    echo -e "${CYAN}=== USB Random 4K Benchmark (30s) ===${RESET}"
    ( fio --name=usb-rand --filename=$USB_FILE \
        --size=256M --bs=4k --rw=randrw --rwmixread=70 \
        --iodepth=32 --direct=1 --time_based --runtime=30 \
        > "$RESULT_DIR/usb_rand.txt" ) &
    progress_bar 30
}

run_sd_seq() {
    echo -e "${CYAN}=== SD Sequential Benchmark ===${RESET}"
    ( fio --name=sd-seq --filename=$SD_FILE \
        --size=1G --bs=1M --rw=readwrite \
        --iodepth=4 --direct=1 --group_reporting \
        > "$RESULT_DIR/sd_seq.txt" ) &
    spin
}

run_sd_rand() {
    echo -e "${CYAN}=== SD Random 4K Benchmark (30s) ===${RESET}"
    ( fio --name=sd-rand --filename=$SD_FILE \
        --size=256M --bs=4k --rw=randrw --rwmixread=70 \
        --iodepth=32 --direct=1 --time_based --runtime=30 \
        > "$RESULT_DIR/sd_rand.txt" ) &
    progress_bar 30
}

cleanup_files() {
    rm -f $USB_FILE $SD_FILE
    echo -e "${GREEN}Temporary .bin benchmark files removed.${RESET}"
}

# --- MENU ---------------------------------------------------------------

while true; do
    clear
    echo -e "${GREEN}===================================================="
    echo "         Raspberry Pi Storage Benchmark Suite"
    echo -e "====================================================${RESET}"
    echo "Choose a benchmark:"
    echo
    echo "  1) Run ALL tests (USB + SD)"
    echo
    echo "  2) USB only – Sequential"
    echo "  3) USB only – Random"
    echo "  4) USB only – All"
    echo
    echo "  5) SD only – Sequential"
    echo "  6) SD only – Random"
    echo "  7) SD only – All"
    echo
    echo "  8) Clean temp files"
    echo "  9) Exit"
    echo
    read -rp "Enter choice [1-9]: " choice

    case $choice in
        1)
            run_usb_seq
            run_usb_rand
            run_sd_seq
            run_sd_rand ;;
        2) run_usb_seq ;;
        3) run_usb_rand ;;
        4) run_usb_seq; run_usb_rand ;;
        5) run_sd_seq ;;
        6) run_sd_rand ;;
        7) run_sd_seq; run_sd_rand ;;
        8) cleanup_files ;;
        9) echo "Goodbye!"; exit 0 ;;
        *) echo -e "${RED}Invalid choice!${RESET}" ;;
    esac

    echo
    read -rp "Press Enter to return to menu..."
done
