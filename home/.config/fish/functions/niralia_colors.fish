function niralia_colors
    set -l config "$__fish_config_dir/../niralia/current"
    set -l generation (path resolve "$config" 2>/dev/null)
    if set -q niralia_generation; and test "$niralia_generation" = "$generation"
        return
    end
    set -g niralia_generation "$generation"
    if test -r "$config/fish"
        while read -l role value
            set -g "niralia_$role" "$value"
        end < "$config/fish"
    else
        set -g niralia_accent blue
        set -g niralia_muted brblack
        set -g niralia_danger red
        set -g niralia_second magenta
        set -g niralia_ink black
        set -g niralia_green green
        set -g niralia_gold yellow
    end
    set -g fish_color_normal $niralia_ink
    set -g fish_color_command $niralia_accent
    set -g fish_color_param $niralia_ink
    set -g fish_color_error $niralia_danger
    set -g fish_color_quote $niralia_green
    set -g fish_color_operator $niralia_second
    set -g fish_color_comment $niralia_muted
    set -g fish_color_autosuggestion $niralia_muted
    set -g fish_color_end $niralia_gold
    set -g fish_color_option $niralia_second
    if string match -q 'foot*' -- "$TERM"; and not set -q SSH_TTY; and test -r "$config/foot.osc"; and isatty stdout
        command cat "$config/foot.osc"
    end
end
