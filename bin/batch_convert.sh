#!/bin/bash

# Loop over files and run convert.sh av1-inplace on each one.
# Pass files explicitly, or use -n/--largest to pick the biggest files in cwd.

CONVERT="${CONVERT:-/home/edwlarkey/bin/convert.sh}"
QUALITY=120

print_usage() {
    cat << EOF
Usage: $0 [options] [file ...]

Convert files to AV1 in place via convert.sh.

Options:
    -n, --largest <count>   Convert the <count> largest files in the current directory
    -h, --help              Show this help

Examples:
    $0 video1.mkv video2.mp4
    $0 -n 5
EOF
}

largest_files() {
    local count="$1"

    # GNU find: "size<TAB>basename", largest first. Filenames with tabs/newlines
    # are not handled; spaces are fine.
    find . -maxdepth 1 -type f -printf '%s\t%f\n' \
        | sort -nr \
        | head -n "$count" \
        | cut -f2-
}

files=()
largest=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        -n|--largest)
            if [ -z "${2:-}" ] || [[ "$2" == -* ]]; then
                echo "Error: $1 requires a count" >&2
                exit 1
            fi
            largest="$2"
            shift 2
            ;;
        -h|--help)
            print_usage
            exit 0
            ;;
        --)
            shift
            files+=("$@")
            break
            ;;
        -*)
            echo "Error: unknown option: $1" >&2
            print_usage
            exit 1
            ;;
        *)
            files+=("$1")
            shift
            ;;
    esac
done

if [ -n "$largest" ]; then
    if ! [[ "$largest" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: count must be a positive integer, got: $largest" >&2
        exit 1
    fi
    if [ "${#files[@]}" -gt 0 ]; then
        echo "Error: pass either -n/--largest or a file list, not both" >&2
        exit 1
    fi

    mapfile -t files < <(largest_files "$largest")
fi

if [ "${#files[@]}" -eq 0 ]; then
    echo "Error: no files to process" >&2
    print_usage
    exit 1
fi

for file in "${files[@]}"; do
    echo "Processing $file..."
    "$CONVERT" av1-inplace -q "$QUALITY" "$file"
done

echo "All files processed."
