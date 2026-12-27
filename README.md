# Celestia add-on manager

## Usage

`./manage_addons.fish [-c/--categories]`

- Scrape the page https://celestia.mobi/resources/categories for add-ons, build a database that mirrors its structure.
- Present a list of addons with the help of the mighty [fzf](https://github.com/junegunn/fzf).
- Categories are marked with '>', installed addons with '*' (can be filtered).
- More addons can be selected by pressing \<tab\> and \<shift-tab\>, filtering is done by fzf.
- Special keys are \<ctrl-a\> (select/deselect all) and \<ctrl-right\> (list members of a category)
- Selecting an installed add-on uninstalls it.
- If `-c/--categories`, only categories are listed to pre-filter the list.

## Environment variables for configuration:
- `__celestia_addons_database` default value `~/.local/share/celestia-addons-manager/`
- `__celestia_extras_dir` default value `/usr/share/celestia/extras`

If you don't want to wait for the scraping (takes hours), copy the provided `all-addons.list` to `$__celestia_addons_database`.

### Dependencies

- Fish shell. The script is written in fish.
- [fzf](https://github.com/junegunn/fzf)
- curl, awk, sed
