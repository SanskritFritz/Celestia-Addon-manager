#!/usr/bin/env fish

# Set up and handle ~/.celestia.cfg
#     and extras/01 .../02 etc folders.
# TODO fix following warning:
# Warning: this function completely overwrites ~/.celestia.cfg!
# argv[1]: extras folder index
function handle_extras
    set --local celestia_cfg "$HOME/.celestia.cfg"
    set --local line_wanted '    "'"$celestia_extras_base"'/'$argv[1]'"'
    if test -f $celestia_cfg;  and grep --silent "$line_wanted" "$celestia_cfg"
        # .celestia.cfg already contains the line needed,
        # so we assume the extras/$argv[1] folder also exists.
        return
    end

    set --local cfg_contents 'Configuration'
    set --append cfg_contents '{'
    set --append cfg_contents '  ExtrasDirectories ['
    for extras_idx in $(seq --equal-width 01 $argv[1])
        # Zero padded numbers are the folder names.
        set --append cfg_contents '    "'"$celestia_extras_base"'/'$extras_idx'"'
        mkdir --parents "$celestia_extras_base/$extras_idx"
    end
    set --append cfg_contents '  ]'
    set --append cfg_contents '}'

    printf '%s\n' $cfg_contents > "$celestia_cfg"

end

# Convert title to a filesystem-safe string.
# argv[1]: Title
function sanitize
    set --local name "$argv[1]"

    # Some special unicode char replacements
    set name (printf '%s' "$name" | sed --regexp-extended '
        s|₁|1|g; s|₀|0|g; s|₂|2|g; s|₃|3|g; s|₄|4|g; s|₅|5|g; s|₆|6|g; s|₇|7|g; s|₈|8|g; s|₉|9|g;
        s|⁰|0|g; s|¹|1|g; s|²|2|g; s|³|3|g; s|⁴|4|g; s|⁵|5|g; s|⁶|6|g; s|⁷|7|g; s|⁸|8|g; s|⁹|9|g;
        s|á|a|g; s|ä|a|g; s|à|a|g; s|é|e|g; s|í|i|g; s|ö|oe|g; s|ő|oe|g; s|ú|u|g; s|ü|ue|g; s|ű|ue|g;
        s|ß|ss|g; s|ǁ|ll|g; s|ò|o|g; s|ō|o|g;
        s|&amp;|and|g;
        ')
    # The remainder can only be ASCII characters, so 'sed' must work in LC_ALL=C locale,
    # otherwise, depending on locale settings, [a-z] can contain unicode characters.
    set name (printf '%s' "$name" | env LC_ALL=C sed --regexp-extended '
        # Remove leading non alphanum
        s|^[^A-Za-z0-9]+||g;
        # Remove trailing non alphanum
        s|[^a-zA-Z0-9]+$||g;
        # Replace anything else with "-"
        s|[^a-zA-Z0-9_]+|-|g;
        ')
    # Finally lowercase all
    set name (string lower "$name")

    printf '%s' "$name"

end


# Scrape all titles and their urls
# argv[1]: URL
# argv[2]: parent folder
# argv[3]: parent title
function scrape_titles
    set --local parent_folder "$argv[2]"
    curl --silent "$argv[1]" | awk -f "titles.awk" |
    while read --local urlpath title
        test -n "$argv[3]";  and set parent_title "$argv[3]: ";
        set folder "/"(sanitize $title)
        set title (printf "$title" | sed 's|&amp;|\&|g')
        echo "$urlpath:$parent_folder$folder:$parent_title$title"
        # Scrape subpage for more titles
        if string match --quiet --regex -- "/(category|categories)/" "$urlpath"
            scrape_titles "https://celestia.mobi/$urlpath" "$parent_folder$folder" "$parent_title$title"
        end
    end
end


# Build a database in the file system based on 'all-addons.list'
# mirroring the addons structure:
# categories and items are subfolders with marker files.
function create_database
    # read < "all-addons.list"
    while read --delimiter ':' --local urlpath folder title
        set --local path "$database/$folder"
        mkdir --parents $path
        # Store url and title.
        echo "$urlpath" > "$path/url"
        echo "$title" > "$path/title"
        # Mark every folder with an empty item type file: categories|category|item
        string match --quiet --groups-only --regex "/(?<item_type>categories|category|item)" "$urlpath"
        touch "$path/$item_type"
    end < "$database/all-addons.list"
end


# Read extras subfolder from database ./item.
# argv[1]: database folder
function get_extras_index
    set --local extras_idx
    read --silent --line extras_idx < "$database/$argv[1]/item"
    # If "item" is empty, set default.
    test -z extras_idx;  and set extras_idx "01"
    printf '%s' "$extras_idx"
end


# Read title from database ./title.
# argv[1]: database folder
function get_title
    set --local title
    read --silent --line title < "$database/$argv[1]/title"
    printf '%s' "$title"
end

# Return '* ' if add-on is installed.
#        '> ' if add-on is a category.
# argv[1]: short folder name.
function set_prefix
    set --local prefix '  '

    if test -f "$database/$argv[1]/item"
        # The file 'item' contains the number to extras/01 .../02 ...
        if test -d "$celestia_extras_base/"$(get_extras_index "$argv[1]")"/$argv[1]"
            set prefix '* '
        end
    else
        set prefix '> '
    end

    printf '%s' "$prefix"
end


# Build the tree for the mighty fzf.
# argv[1]: full folder name ($database/*).
function build_tree
    # Only list folders.
    for longname in "$argv[1]"/*/
        set --local shortname (string match --groups-only --regex -- "^$database/([^)]+)/\$" "$longname")

        if test -f "$longname/item";  and test $only_categories -eq 1;
            # No items listed when -c/--categories.
            continue
        end

        printf '%s\n' (set_prefix $shortname)(get_title "$shortname")(printf '\t')"($shortname)"
        build_tree "$longname"
    end
end


# Install add-on
# argv[1]: database folder
function install_addon
    set --local title $(get_title "$argv[1]")
    set --local extras_idx $(get_extras_index "$argv[1]")
    set --local url "https://celestia.mobi/"(cat "$database/$argv[1]/url")"/addon.zip"
    set --local addon_zip "$database/$argv[1]/addon.zip"

    echo "* Installing: $title"
    if not test -f "$addon_zip"
        # Download addon.zip if not already there.
        # Warning: this way it's not checked if new version is available.
        curl --silent --show-error --location --output "$addon_zip" "$url"
    end
    mkdir --parents "$celestia_extras_base/$extras_idx/$argv[1]"
    bsdtar -xf "$addon_zip" -C "$celestia_extras_base/$extras_idx/$argv[1]"
end


# Uninstall add-on
# argv[1]: database folder
function uninstall_addon
    set --local title $(get_title "$argv[1]")
    set --local extras_idx $(get_extras_index "$argv[1]")

    echo "* Uninstalling: $title"
    rm --recursive "$celestia_extras_base/$extras_idx/$argv[1]"
end


# Main entry
# argv[1]: category to start from.
function main
    set sciptname $(status basename)
    set footer $(printf '%s\n%s\n%s' \
        "Markers:   * installed;  > category;" \
        "Shortcuts: <ctrl-a> select/deselect all; <ctrl-right> list members of category" \
        "For more see https://shortcut-tools.com/en/shortcuts/fzf/" | string collect)

    # No multiselect is allowed when only categories are listed
    test $only_categories -eq 0;  and set --local multiselect "--multi"

    build_tree "$database/$argv[1]" |
    column --table --separator (printf '\t') |
    fzf --exact $multiselect --layout=reverse --no-sort --footer "$footer" \
        --bind 'ctrl-a:toggle-all' \
        --bind 'ctrl-right:transform-query(./extract-pattern.sh {})' |
    while read --local selected_row
        set --local folder (string match --regex --groups-only -- ' \(([^)]+)\)$' "$selected_row")
        if test $only_categories -eq 0
            if test (string match --regex '^> ' "$selected_row")
                printf '%s\n\n' "I can't (un)install a category. Select its members."
                continue
            end
            if test (string match --regex '^\*' "$selected_row")
                uninstall_addon "$folder"
            else
                install_addon "$folder"
            end
        else
            set only_categories 0
            main "$folder"
        end
    end
end


# Main entry.

# ** CONFIG **
# __celestia_addons_database
# __celestia_extras_base


# The "extras/01" folder will have those addons that don't depend on others.
# The rest will go down to the next, as dependencies define it (/02, /03 etc).
# FIXME .celestia.cfg must be adjusted for more dirs!
set --global celestia_extras_base "$HOME/.local/share/celestia-addons-manager/extras"
set --query __celestia_extras_base;  and set celestia_extras_base "$__celestia_extras_base"

# Database of addons, as scraped from homepage.
set --global database "$HOME/.local/share/celestia-addons-manager/database/"
set --query __celestia_addons_database;  and set database "$__celestia_addons_database"

# Command line flags:
# -c/--categories
# Categories view just pre-selects, then populate the list only for that category.
# argv[1]: Path to use under $database.
argparse 'c/categories' -- $argv
set --global only_categories 0
set --query _flag_categories; and set only_categories 1

if not test -f "$database/all-addons.list"
    echo "Missing '$database/all-addons.list'."
    echo "It will be created by scraping all add-on URLs from the home page."
    echo "This will take considerable amount of time (several hours)."
    read -P "Press Enter to continue or ctrl-c to abort.";  or exit

    scrape_titles 'https://celestia.mobi/resources/categories' | tee "$database/all-addons.list"
end

# Check if database exists.
if test $(count "$database/"*/title) -eq 0
    echo "Create missing database..."
    create_database
end

main "$argv[1]"
