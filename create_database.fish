#!/usr/bin/env fish

# Build a database in the file system based on 'all-addons.list'
# mirroring the addons structure:
# categories and items are subfolders with marker files.

# read < "all-addons.list"
while read --delimiter ':' --local urlpath folder title
    # FIXME "~/.local/share/celestia-addons/database/
    set --local path "./database/$folder"
    mkdir --parents $path
    echo "$urlpath" > "$path/url"
    echo "$title" > "$path/title"
    # Mark every folder with an empty item type file: categories|category|item
    string match --quiet --groups-only --regex "/(?<item_type>categories|category|item)" "$urlpath"
    touch "$path/$item_type"
end < "all-addons.list"
