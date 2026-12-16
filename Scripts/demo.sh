#!/bin/sh
# Generate a new disposable Folder Transfer example. Accept no external paths.
set -eu
umask 077
demo=$(mktemp -d /private/tmp/AfterCopy-Demo-XXXXXXXX)
source_dir="$demo/Originals"
copy_dir="$demo/Copies"
mkdir -p "$source_dir" "$copy_dir/Trip"
printf 'reorganized\n' > "$source_dir/notes.txt"
printf 'reorganized\n' > "$copy_dir/Trip/notes.txt"
printf 'blue\n' > "$source_dir/color.txt"
printf 'gold\n' > "$copy_dir/color.txt"
printf 'renamed document\n' > "$source_dir/plan.txt"
printf 'renamed document\n' > "$copy_dir/itinerary.txt"
printf 'all of the pages\n' > "$source_dir/book.txt"
printf 'all\n' > "$copy_dir/book.txt"
printf 'never copied to the archive\n' > "$source_dir/omitted.txt"
printf 'Folder Transfer · Superset\nSource       %s\nDestination  %s\n' "$source_dir" "$copy_dir"
