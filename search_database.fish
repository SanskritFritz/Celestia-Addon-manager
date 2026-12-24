#!/usr/bin/env fish

# Return * if add-on is installed.
# argv[1]: short folder name
function is_installed
#    printf "/usr/share/celestia/extras/$argv[1]"
    if test -d "/usr/share/celestia/extras/$argv[1]"
        printf "* "
    else
        printf "  "
    end
end


# Build the tree for the mighty fzf.
# argv[1]: folder name (./database/*).
function build_tree
    for longname in "$argv[1]/"*/
        # Only print the shortest version of a folder.
        set --local shortname (string match --groups-only --regex -- '^\./database/([^)]+)/$' "$longname")
        printf '%s\n' (is_installed $shortname)(cat "./$longname/title")(printf '\t')"($shortname)" 
        build_tree "$longname"
    end
end


# argv[1]: folder
function install_addon
    set --local url "https://celestia.mobi/"(cat "./database/$argv[1]/url")
    echo "$url"
    echo "install: /usr/share/celestia/extras/$argv[1]"

end

function uninstall_addon
    echo "uninstall"
end


# Main
build_tree "./database" |
column --table --separator (printf '\t') | fzf --exact --multi |
while read --local selected_row
    set --local folder (string match --regex --groups-only -- ' \(([^)]+)\)$' "$selected_row")
    if test (string match --regex '^\*' "$selected_row")
        uninstall_addon "$folder"
    else
        install_addon "$folder"
    end
end
