#!/bin/sh

# This script is called by fzf, for the <ctrl-right> query.
printf '%s' "$1" | sed --regexp-extended 's|^[ *] [ >] .*( \(.*)[)/]$|\1/|'
