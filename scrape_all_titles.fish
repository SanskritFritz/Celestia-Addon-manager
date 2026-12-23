#!/usr/bin/env fish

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
# argv[2]: parent folders
function scrape_titles
    set --local parent_folder_name "$argv[2]"
    curl --silent "$argv[1]" | awk -f "titles.awk" |
    while read --local path title
        set folder_name "/"(sanitize $title)
        echo "$path:$parent_folder_name$folder_name:$title"
        set --local url "https://celestia.mobi/$path"
        # Scrape subpage for more titles, except for "Scripts"
        if not string match --quiet "/scripts" "$folder_name"; \
        and string match --quiet --regex "/(category|categories)/" "$path"
            scrape_titles "$url" "$parent_folder_name$folder_name"
        end
    end
end

# Main
scrape_titles 'https://celestia.mobi/resources/categories' | tee all-addons.list
