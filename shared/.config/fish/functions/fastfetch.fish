function fastfetch --wraps fastfetch
    if test "$TERM" = xterm-kitty
        command fastfetch --logo-type kitty-direct $argv
    else
        command fastfetch $argv
    end
end
