# Settings for setup.ps1. Edit these to customize; setup.ps1 loads this file first.

# Theme colors as "r;g;b". Used by the prompt, typed commands, command output, ls and gcc.
$ThemeRgb = [ordered]@{
    Gray    = '107;107;120'
    Blue    = '122;162;247'
    Magenta = '199;146;234'
    Cyan    = '125;207;255'
    Green   = '158;206;106'
    Yellow  = '224;175;104'
    Red     = '240;113;120'
}

# Prompt icon: plain-text frames, one per tick. Every frame of a set must have the same width.
# To switch, comment the active line and uncomment another.
$PromptIcons = @('·', '✢', '✳', '✶', '✻', '✽', '✻', '✶', '✳', '✢')                                 # star
# $PromptIcons = @('◐', '◓', '◑', '◒')                                                             # moon
# $PromptIcons = @('⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏')                               # spinner
# $PromptIcons = @('⠁', '⠂', '⠄', '⡀', '⢀', '⠠', '⠐', '⠈')                                         # orbit
# $PromptIcons = @('◜', '◠', '◝', '◞', '◡', '◟')                                                   # arc
# $PromptIcons = @('◴', '◷', '◶', '◵')                                                             # clock
# $PromptIcons = @('▁', '▂', '▃', '▄', '▅', '▆', '▇', '█', '▇', '▆', '▅', '▄', '▃', '▂')           # pulse
# $PromptIcons = @('⚀', '⚁', '⚂', '⚃', '⚄', '⚅')                                                   # dice
# $PromptIcons = @('▁▃▅▇', '▃▅▇▅', '▅▇▅▃', '▇▅▃▁', '▅▃▁▃', '▃▁▃▅')                                 # wave
# $PromptIcons = @('▰▱▱▱', '▰▰▱▱', '▰▰▰▱', '▰▰▰▰', '▱▰▰▰', '▱▱▰▰', '▱▱▱▰', '▱▱▱▱')                 # progress
# $PromptIcons = @('●····', '·●···', '··●··', '···●·', '····●', '···●·', '··●··', '·●···')         # bounce

# Icon color(s), by theme name. With several, the color changes on every tick,
# e.g. @('Red', 'Yellow', 'Green', 'Cyan', 'Blue', 'Magenta') for a rainbow.
$PromptIconColors = @('Yellow')

# Speeds while waiting at the prompt. For one session only: Set-PromptSpeed 200 5
$PromptIconMs = 500          # icon: one frame every N milliseconds (PowerShell cannot go below ~300 ms)
$PromptRefreshSeconds = 5    # git status and system stats: refreshed every N seconds

# ls icons by file name or extension. Folders are 📁, links 🔗, anything else 📄.
$FileIcons = @{
    '.c' = '📜'; '.h' = '📜'; '.cpp' = '📜'; '.hpp' = '📜'; '.js' = '📜'; '.ts' = '📜'; '.sh' = '📜'
    '.ps1' = '📜'; '.psm1' = '📜'; '.psd1' = '📜'; '.java' = '☕'; '.jar' = '☕'; '.py' = '🐍'
    '.exe' = '🚀'; '.bat' = '🚀'; '.cmd' = '🚀'
    'makefile' = '🔨'; 'cmakelists.txt' = '🔨'
    '.zip' = '📦'; '.tar' = '📦'; '.gz' = '📦'; '.tgz' = '📦'; '.7z' = '📦'; '.rar' = '📦'
    '.png' = '🎨'; '.jpg' = '🎨'; '.jpeg' = '🎨'; '.gif' = '🎨'; '.svg' = '🎨'; '.ico' = '🎨'
    '.pdf' = '📕'; '.xlsx' = '📊'; '.csv' = '📊'
    '.json' = '🔧'; '.yml' = '🔧'; '.yaml' = '🔧'; '.xml' = '🔧'; '.toml' = '🔧'; '.ini' = '🔧'; '.ps1xml' = '🔧'
    '.o' = '🧩'; '.obj' = '🧩'; '.class' = '🧩'; '.log' = '🧩'
    '.gitignore' = '🌿'; '.gitattributes' = '🌿'
}
