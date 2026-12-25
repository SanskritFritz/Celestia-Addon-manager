#!/bin/sh

printf '%s' "$1" | sed --regexp-extended 's|^[ *] [ >] .*( \(.*)[)/]$|\1/|'
