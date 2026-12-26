#!/usr/bin/env fish

# Return * if add-on is installed.
# argv[1]: short folder name.
function prefix
    set --local is_installed " "
    if test -d "/usr/share/celestia/extras/$argv[1]"
        set is_installed "*"
    end
    set --local is_category ">"
    if test -f "./database/$argv[1]/item"
        set is_category " "
    end
    printf '%s %s ' "$is_installed" "$is_category"
end


# Build the tree for the mighty fzf.
# argv[1]: folder name (./database/*).
function build_tree
    for longname in "$argv[1]"/*/
        # Only list folders.
        set --local shortname (string match --groups-only --regex -- '^\./database/([^)]+)/$' "$longname")

        if test -f "./$longname/item";  and test $only_categories -eq 1;
            # No items listed when -c/--categories.
            continue
        end

        printf '%s\n' (prefix $shortname)(cat "./$longname/title")(printf '\t')"($shortname)"
        build_tree "$longname"
    end
end


# argv[1]: folder
function install_addon
    set --local url "https://celestia.mobi/"(cat "./database/$argv[1]/url")
    echo "install: /usr/share/celestia/extras/$argv[1]"

end


function uninstall_addon
    echo "uninstall"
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

    build_tree "./database/$argv[1]" |
    column --table --separator (printf '\t') |
    fzf --exact $multiselect --layout=reverse --no-sort --footer "$footer" \
        --bind 'ctrl-a:toggle-all' \
        --bind 'ctrl-right:transform-query(./extract-pattern.sh {})' |
    while read --local selected_row
        set --local folder (string match --regex --groups-only -- ' \(([^)]+)\)$' "$selected_row")
        echo "$selected_row"
        if test $only_categories -eq 0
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


# Command line flags:
# -c/--categories
# Categories view just pre-selects, then populate the list only for that category.
# argv[1]: Path to use under ./database.
argparse 'c/categories' -- $argv
set --global only_categories 0
set --query _flag_categories; and set only_categories 1

main "$argv[1]"
