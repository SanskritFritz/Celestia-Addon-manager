# Collect all category/item URLs from the webpage.

/<a class="secondary-container gallery-container" href=/ {
    if (match($0, /href="(\/resources\/(category|categories|item)\/.*)">/, path))
        paths[++path_idx]=path[1]
}

/<p class="gallery-title">(.*)<\/p>/ {
    if (match($0, /<p class="gallery-title">(.*)<\/p>/, title))
        titles[++title_idx]=title[1]
}

END {
    if (path_idx == title_idx) {
        for (i=1; i<=title_idx; i++) {
            print (paths[i] " " titles[i])
        }
    }
}
