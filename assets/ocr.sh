#!/usr/bin/env bash

# Reads the text in a capture of a screen region. The shell picks the region with its own region
# picker and passes the capture as the first argument (see modules/areapicker/AreaPicker.qml).

image=$1
[ -f "$image" ] || exit 0

if ! command -v tesseract >/dev/null; then
    notify-send -a caelestia-shell -u critical "OCR" "tesseract is not installed"
    exit 1
fi

# Polish and English, whichever are installed
langs=$(tesseract --list-langs 2>/dev/null | grep -xE 'pol|eng' | paste -sd+)
if [ -z "$langs" ]; then
    notify-send -a caelestia-shell -u critical "OCR" "Install tesseract-data-eng and tesseract-data-pol"
    exit 1
fi

# $(...) drops the trailing newlines, and tesseract ends its output with a form feed
text=$(tesseract "$image" stdout -l "$langs" 2>/dev/null | tr -d '\f')

if [ -n "$text" ]; then
    printf '%s' "$text" | wl-copy
    notify-send -a caelestia-shell "OCR" "Text copied to clipboard"
else
    notify-send -a caelestia-shell -u low "OCR" "No text detected"
fi
