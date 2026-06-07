# rpi-benchmark

A shell-based benchmark suite for Raspberry Pi storage performance.
This script is desiged to be run on a Raspbian OS.

## What’s included

- `storage/storage-bench_v1.sh` — storage benchmarking script v1
- `storage/storage-bench_v2.sh` — storage benchmarking script v2

## Purpose

Capture sequential and random I/O metrics on Raspberry Pi storage devices and compare runs across versions.

## Usage

1. `cd storage`
2. `chmod +x storage-bench_v1.sh storage-bench_v2.sh`
3. `./storage-bench_v1.sh`
4. `./storage-bench_v2.sh`

## Notes

- Designed for quick manual experiments and lightweight automation.
- Adjust block sizes and test durations inside scripts as needed.
