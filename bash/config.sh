# Settings for setup.sh. Edit these to customize; setup.sh loads this file first.

# Theme colors as "r;g;b". Used by the prompt, ls and gcc.
declare -A THEME_RGB=(
    [gray]='107;107;120'   [blue]='122;162;247'  [magenta]='199;146;234' [cyan]='125;207;255'
    [green]='158;206;106'  [yellow]='224;175;104' [red]='240;113;120'
)

# Prompt icon: plain-text frames, one per tick. Every frame of a set must have the same width.
# To switch, comment the active line and uncomment another.
PROMPT_ICONS=(· ✢ ✳ ✶ ✻ ✽ ✻ ✶ ✳ ✢)                                     # star
# PROMPT_ICONS=(◐ ◓ ◑ ◒)                                               # moon
# PROMPT_ICONS=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)                                   # spinner
# PROMPT_ICONS=(⠁ ⠂ ⠄ ⡀ ⢀ ⠠ ⠐ ⠈)                                       # orbit
# PROMPT_ICONS=(◜ ◠ ◝ ◞ ◡ ◟)                                           # arc
# PROMPT_ICONS=(◴ ◷ ◶ ◵)                                               # clock
# PROMPT_ICONS=(▁ ▂ ▃ ▄ ▅ ▆ ▇ █ ▇ ▆ ▅ ▄ ▃ ▂)                           # pulse
# PROMPT_ICONS=(⚀ ⚁ ⚂ ⚃ ⚄ ⚅)                                           # dice
# PROMPT_ICONS=(▁▃▅▇ ▃▅▇▅ ▅▇▅▃ ▇▅▃▁ ▅▃▁▃ ▃▁▃▅)                         # wave
# PROMPT_ICONS=(▰▱▱▱ ▰▰▱▱ ▰▰▰▱ ▰▰▰▰ ▱▰▰▰ ▱▱▰▰ ▱▱▱▰ ▱▱▱▱)                 # progress
# PROMPT_ICONS=(●···· ·●··· ··●·· ···●· ····● ···●· ··●·· ·●···)       # bounce

# Icon color(s), by theme name. With several, the color changes on every tick,
# e.g. (red yellow green cyan blue magenta) for a rainbow.
PROMPT_ICON_COLORS=(yellow)

# Speeds while waiting at the prompt. For one session only: prompt_speed 200 5
PROMPT_ICON_MS=500            # icon: one frame every N milliseconds
PROMPT_REFRESH_SECONDS=5      # git status and system stats: refreshed every N seconds
PROMPT_ANIMATE=1              # 0 = static prompt (for one session: prompt_anim_stop / prompt_anim_start)
