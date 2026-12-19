# Terminal setup for bash (Linux): theme, icon ls, animated two-line prompt with git and system stats.
# Load it from ~/.bashrc:  source "<path to repo>/bash/setup.sh"

[[ $- == *i* ]] || return 0   # interactive shells only

# zsh (the macOS default) has its own version; macOS's /bin/bash is 3.2, too old for this file.
if [[ -z $BASH_VERSION ]]; then
    echo 'xf-setup: bash/setup.sh is for bash. In zsh use: source ~/.xf-setup/zsh/setup.zsh' >&2; return 0
fi
if (( BASH_VERSINFO[0] < 4 )); then
    echo "xf-setup: needs bash 4 or newer (this is $BASH_VERSION). On macOS use zsh/setup.zsh, or brew install bash." >&2; return 0
fi

# Colors, icons and speeds live in config.sh next to this file.
source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

# ---------------------------------------------------------------------------
# Theme: one palette (THEME_RGB in config.sh) for the prompt, ls and gcc
# ---------------------------------------------------------------------------
declare -A __p_c
for __k in "${!THEME_RGB[@]}"; do __p_c[$__k]=$'\e[38;2;'"${THEME_RGB[$__k]}m"; done
unset __k
__p_rs=$'\e[0m'

# ls --color (used by `ls -l`, `ls -a`, pipes...) and gcc / make errors
LS_COLORS="di=1;38;2;${THEME_RGB[blue]}:ln=38;2;${THEME_RGB[cyan]}:ex=38;2;${THEME_RGB[green]}"
for __x in c h cpp hpp java py js ts sh ps1; do LS_COLORS+=":*.$__x=38;2;${THEME_RGB[yellow]}"; done
for __x in zip tar gz tgz 7z rar; do LS_COLORS+=":*.$__x=38;2;${THEME_RGB[red]}"; done
for __x in o obj class log; do LS_COLORS+=":*.$__x=38;2;${THEME_RGB[gray]}"; done
unset __x
export LS_COLORS
export GCC_COLORS="error=01;38;2;${THEME_RGB[red]}:warning=01;38;2;${THEME_RGB[yellow]}:note=01;38;2;${THEME_RGB[cyan]}:caret=01;38;2;${THEME_RGB[green]}:locus=38;2;${THEME_RGB[blue]}:quote=38;2;${THEME_RGB[magenta]}"

# ---------------------------------------------------------------------------
# ls: minimal grid of "icon name" for a plain `ls` or `ls <dir>` on the terminal.
# Options (ls -l, ls -a...), several paths or pipes use the real ls.
# ---------------------------------------------------------------------------
__p_file_style() {  # $1 = path -> sets __icon and __color
    local n=${1##*/}; n=${n,,}
    __color=''
    if [[ -L $1 ]]; then __icon='🔗'; __color=${__p_c[cyan]}; return; fi
    if [[ -d $1 ]]; then __icon='📁'; __color=$'\e[1m'${__p_c[blue]}; return; fi
    case $n in
        makefile|cmakelists.txt) __icon='🔨' ;;
        .gitignore|.gitattributes) __icon='🌿' ;;
        *.c|*.h|*.cpp|*.hpp|*.js|*.ts|*.sh|*.ps1|*.psm1|*.psd1) __icon='📜'; __color=${__p_c[yellow]} ;;
        *.java|*.jar) __icon='☕'; __color=${__p_c[yellow]} ;;
        *.py) __icon='🐍'; __color=${__p_c[yellow]} ;;
        *.zip|*.tar|*.gz|*.tgz|*.7z|*.rar) __icon='📦'; __color=${__p_c[red]} ;;
        *.png|*.jpg|*.jpeg|*.gif|*.svg|*.ico) __icon='🎨' ;;
        *.pdf) __icon='📕' ;;
        *.xlsx|*.csv) __icon='📊' ;;
        *.json|*.yml|*.yaml|*.xml|*.toml|*.ini) __icon='🔧' ;;
        *.o|*.obj|*.class|*.log) __icon='🧩'; __color=${__p_c[gray]} ;;
        *) if [[ -x $1 ]]; then __icon='🚀'; __color=${__p_c[green]}; else __icon='📄'; fi ;;
    esac
}

# Most distro .bashrc files define alias ls='ls --color=auto'. Aliases expand while bash reads a line,
# so "ls() {" would become "ls --color=auto() {" (a syntax error), and the alias would also hide these
# functions. Drop the aliases first and use the "function" keyword, which is never alias-expanded.
unalias ls tree 2>/dev/null

function ls {
    if [[ ! -t 1 || $# -gt 1 || $1 == -* || ( $# -eq 1 && ! -d $1 ) ]]; then
        command ls --color=auto "$@"; return
    fi
    local dir=${1:-.} f __icon __color max=0 cells=() lens=()
    local -a dirs=() files=()
    local nullglob; nullglob=$(shopt -p nullglob); shopt -s nullglob
    for f in "$dir"/*; do if [[ -d $f ]]; then dirs+=("$f"); else files+=("$f"); fi; done
    eval "$nullglob"
    for f in "${dirs[@]}" "${files[@]}"; do
        __p_file_style "$f"
        local name=${f##*/}
        cells+=("$__icon $__color$name$__p_rs")
        lens+=($(( ${#name} + 3 )))   # emoji is 2 columns wide, plus a space
        (( ${#name} + 3 > max )) && max=$(( ${#name} + 3 ))
    done
    (( ${#cells[@]} )) || return 0
    local width=$(( max + 2 )) cols=$(( ${COLUMNS:-80} / (max + 2) )) i
    (( cols < 1 )) && cols=1
    for i in "${!cells[@]}"; do
        if (( (i + 1) % cols == 0 || i == ${#cells[@]} - 1 )); then printf '%s\n' "${cells[i]}"
        else printf '%s%*s' "${cells[i]}" $(( width - lens[i] )) ''; fi
    done
}

# tree: folders and files as a tree, with the same icons and colors as ls. Folders first; hidden files only with -a.
#   tree [dir] [-L depth] [-a] [-d] [-h]      other options, or output to a pipe, use the real tree when installed
function tree {
    local dir=. arg k
    local -a split=()
    __p_tree_depth=999999; __p_tree_all=0; __p_tree_dirsonly=0; __p_tree_size=0
    # combined short flags work like ls: -dha -> -d -h -a, -aL 2 -> -a -L 2
    for arg in "$@"; do
        if [[ $arg =~ ^-[a-zA-Z]{2,}$ ]]; then
            for (( k = 1; k < ${#arg}; k++ )); do split+=("-${arg:k:1}"); done
        else
            split+=("$arg")
        fi
    done
    set -- "${split[@]}"
    for arg in "$@"; do
        case $arg in -L|-L[0-9]*|-a|-d|-h|--help|[0-9]*) ;; -*) command tree "$@"; return ;; esac
    done
    # type -P: only a real tree program counts (command -v would also find this function)
    if [[ ! -t 1 ]] && type -P tree >/dev/null; then command tree "$@"; return; fi
    while (( $# )); do
        case $1 in
            -L) __p_tree_depth=$2; shift 2 ;;
            -L[0-9]*) __p_tree_depth=${1#-L}; shift ;;
            -a) __p_tree_all=1; shift ;;
            -d) __p_tree_dirsonly=1; shift ;;
            -h) __p_tree_size=1; shift ;;
            --help)
                printf '%s\n' 'tree [folder] [-L depth] [-a] [-d] [-h]' \
                    '  -L n  only n levels deep        -a  include hidden files' \
                    '  -d    folders only              -h  file sizes (4.2K, 12M)' \
                    'Other options, or output to a pipe, run the system tree program.'
                return ;;
            *) dir=$1; shift ;;
        esac
    done
    [[ -d $dir ]] || { echo "tree: $dir: not a folder" >&2; return 1; }
    local globs; globs=$(shopt -p nullglob dotglob)
    shopt -s nullglob; (( __p_tree_all )) && shopt -s dotglob || shopt -u dotglob
    __p_tree_dirs=0; __p_tree_files=0
    __p_file_style "$dir"
    printf '%s %s%s%s\n' "$__icon" "$__color" "$(basename "$(cd "$dir" && pwd)")" "$__p_rs"
    __p_tree "$dir" '' 1
    eval "$globs"
    if (( __p_tree_dirsonly )); then printf '\n%s%d folders%s\n' "${__p_c[gray]}" "$__p_tree_dirs" "$__p_rs"
    else printf '\n%s%d folders, %d files%s\n' "${__p_c[gray]}" "$__p_tree_dirs" "$__p_tree_files" "$__p_rs"; fi
}
__p_hsize() {  # $1 = bytes -> REPLY in tree -h style: 512, 4.2K, 12M
    local units=(B K M G T) u=1 t
    if (( $1 < 1024 )); then REPLY=$1; return; fi
    t=$(( $1 * 10 / 1024 ))   # tenths of the unit
    while (( t >= 10240 && u < 4 )); do t=$(( t / 1024 )); (( u++ )); done
    if (( t < 100 )); then REPLY="$(( t / 10 )).$(( t % 10 ))${units[u]}"; else REPLY="$(( (t + 5) / 10 ))${units[u]}"; fi
}
__p_tree() {  # $1 = folder, $2 = line prefix, $3 = level
    local f __icon __color i last branch size
    local -a dirs=() files=() items
    for f in "$1"/*; do if [[ -d $f && ! -L $f ]]; then dirs+=("$f"); else files+=("$f"); fi; done
    (( __p_tree_dirsonly )) && files=()
    items=("${dirs[@]}" "${files[@]}")
    for i in "${!items[@]}"; do
        f=${items[i]}; last=$(( i == ${#items[@]} - 1 ))
        if (( last )); then branch='└── '; else branch='├── '; fi
        __p_file_style "$f"
        size=
        if (( __p_tree_size )) && [[ -f $f ]]; then
            __p_hsize "$(stat -c %s -- "$f" 2>/dev/null || wc -c < "$f")"; size="  ${__p_c[gray]}$REPLY$__p_rs"
        fi
        printf '%s%s%s%s%s %s%s%s%s\n' "${__p_c[gray]}" "$2" "$branch" "$__p_rs" "$__icon" "$__color" "${f##*/}" "$__p_rs" "$size"
        if [[ -d $f && ! -L $f ]]; then
            (( __p_tree_dirs++ ))
            # links are listed but not followed, so a link loop cannot recurse forever
            if (( $3 < __p_tree_depth )); then
                if (( last )); then __p_tree "$f" "$2    " $(( $3 + 1 )); else __p_tree "$f" "$2│   " $(( $3 + 1 )); fi
            fi
        else
            (( __p_tree_files++ ))
        fi
    done
}

# ---------------------------------------------------------------------------
# Prompt
# ---------------------------------------------------------------------------
# Icon frames, colors and speeds: PROMPT_ICONS, PROMPT_ICON_COLORS, PROMPT_ICON_MS, PROMPT_REFRESH_SECONDS,
# PROMPT_ANIMATE in config.sh
__p_default_speed=("$PROMPT_ICON_MS" "$PROMPT_REFRESH_SECONDS")   # what prompt_speed with no arguments goes back to
__p_frame=0
__p_pid=
__p_state=${XDG_RUNTIME_DIR:-/tmp}/setup-prompt.$$   # latest stats, written by the background animator

prompt_speed() {  # prompt_speed 200 5 -> icon every 200 ms, git and stats every 5 s (from the next prompt)
    PROMPT_ICON_MS=${1:-${__p_default_speed[0]}}; PROMPT_REFRESH_SECONDS=${2:-${__p_default_speed[1]}}
}
prompt_anim_stop()  { PROMPT_ANIMATE=0; __p_stop; }
prompt_anim_start() { PROMPT_ANIMATE=1; }

# Git summary: branch, ahead/behind the remote, staged / modified / untracked counts.
# Sets __p_git_plain (for width math) and __p_git_colored; both empty outside a repo.
__p_git() {
    __p_git_plain=; __p_git_colored=
    local out line branch= ahead=0 behind=0 staged=0 modified=0 untracked=0
    out=$(git status --porcelain=v2 --branch 2>/dev/null) || return 0
    while IFS= read -r line; do
        case $line in
            '# branch.head '*) branch=${line#'# branch.head '} ;;
            '# branch.ab '*) set -- ${line#'# branch.ab '}; ahead=${1#+}; behind=${2#-} ;;
            [12u]' '*) [[ ${line:2:1} != . ]] && ((staged++)); [[ ${line:3:1} != . ]] && ((modified++)) ;;
            '? '*) ((untracked++)) ;;
        esac
    done <<< "$out"
    __p_git_plain=" ⎇ $branch"; __p_git_colored=" ${__p_c[magenta]}⎇ $branch$__p_rs"
    local p color sym n
    for p in "cyan ↑ $ahead" "cyan ↓ $behind" "green + $staged" "yellow ~ $modified" "gray ? $untracked"; do
        read -r color sym n <<< "$p"
        (( n )) || continue
        __p_git_plain+=" $sym$n"; __p_git_colored+=" ${__p_c[$color]}$sym$n$__p_rs"
    done
}

# System stats: cpu / gpu (if any) / ram in %, network down/up in Mbps.
# Needs two calls to measure cpu and network; previous counters live in the calling process.
__p_net_ifaces() {  # WiFi interfaces, else the default-route one, else everything but lo
    local d ifs=()
    [[ -d /sys/class/net ]] || return 0   # no sysfs (not Linux): no network stats
    for d in /sys/class/net/*; do [[ -d $d/wireless ]] && ifs+=("${d##*/}"); done
    if (( ! ${#ifs[@]} )); then
        local dev; dev=$(ip route show default 2>/dev/null | awk '{for (i=1;i<NF;i++) if ($i=="dev") {print $(i+1); exit}}')
        [[ -n $dev ]] && ifs=("$dev")
    fi
    if (( ! ${#ifs[@]} )); then for d in /sys/class/net/*; do [[ ${d##*/} != lo ]] && ifs+=("${d##*/}"); done; fi
    echo "${ifs[@]}"
}
__p_sample() {
    __p_stats_plain=; __p_stats_colored=
    local cpu= gpu= ram= label value color
    # cpu: non-idle share of jiffies since the last sample
    local _c user nice sys idle iow irq sirq steal _rest
    read -r _c user nice sys idle iow irq sirq steal _rest < /proc/stat
    local total=$(( user + nice + sys + idle + ${iow:-0} + ${irq:-0} + ${sirq:-0} + ${steal:-0} )) idle_all=$(( idle + ${iow:-0} ))
    if [[ -n $__p_prev_total ]] && (( total > __p_prev_total )); then
        cpu=$(( 100 * ( (total - __p_prev_total) - (idle_all - __p_prev_idle) ) / (total - __p_prev_total) ))
    fi
    __p_prev_total=$total; __p_prev_idle=$idle_all
    # ram: used share (MemAvailable, or MemFree on older kernels)
    local k v mem_total= mem_avail= mem_free=
    while read -r k v _; do
        case $k in MemTotal:) mem_total=$v ;; MemFree:) mem_free=$v ;; MemAvailable:) mem_avail=$v ;; esac
    done < /proc/meminfo
    mem_avail=${mem_avail:-$mem_free}
    [[ -n $mem_total && -n $mem_avail ]] && ram=$(( 100 - 100 * mem_avail / mem_total ))
    # gpu: NVIDIA via nvidia-smi, AMD via sysfs; nothing found -> not shown
    if command -v nvidia-smi >/dev/null 2>&1; then
        gpu=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1); gpu=${gpu//[^0-9]/}
    else
        local f; for f in /sys/class/drm/card*/device/gpu_busy_percent; do [[ -r $f ]] && { read -r gpu < "$f"; break; }; done
    fi
    for label in cpu gpu ram; do   # items 2 spaces apart: "  cpu 12%  gpu 3%  ram 61%"
        value=${!label}; [[ -n $value ]] || continue
        if (( value >= 80 )); then color=${__p_c[red]}; elif (( value >= 50 )); then color=${__p_c[yellow]}; else color=${__p_c[green]}; fi
        __p_stats_plain+="  $label $value%"; __p_stats_colored+="  ${__p_c[gray]}$label$__p_rs $color$value%$__p_rs"
    done
    # network: bytes*8 per microsecond = Mbit/s (computed in hundredths)
    local i rx=0 tx=0 b now=${EPOCHREALTIME/[.,]/}
    : "${__p_ifaces=$(__p_net_ifaces)}"
    [[ -n $__p_ifaces ]] || return 0
    for i in $__p_ifaces; do
        read -r b 2>/dev/null < "/sys/class/net/$i/statistics/rx_bytes" && rx=$(( rx + b ))
        read -r b 2>/dev/null < "/sys/class/net/$i/statistics/tx_bytes" && tx=$(( tx + b ))
    done
    if [[ -n $__p_prev_now ]] && (( now > __p_prev_now )); then
        local us=$(( now - __p_prev_now )) down up
        __p_mbps $(( (rx - __p_prev_rx) * 800 / us )); down=$REPLY
        __p_mbps $(( (tx - __p_prev_tx) * 800 / us )); up=$REPLY
        __p_stats_plain+="  net ⇣$down ⇡$up"; __p_stats_colored+="  ${__p_c[gray]}net$__p_rs ${__p_c[cyan]}⇣$down ⇡$up$__p_rs"
    fi
    __p_prev_rx=$rx; __p_prev_tx=$tx; __p_prev_now=$now
}
__p_mbps() {  # $1 = hundredths of Mbps -> REPLY "0.04" below 1, "4.2" below 10, "35" above
    local t=$(( $1 < 0 ? 0 : $1 ))
    if (( t < 100 )); then printf -v REPLY '0.%02d' "$t"
    elif (( t < 1000 )); then REPLY="$(( t / 100 )).$(( t / 10 % 10 ))"
    else REPLY=$(( t / 100 )); fi
}

# Icon for a frame counter -> __p_icon (plain) and __p_icon_colored. The counter only grows, so icons
# and colors (PROMPT_ICON_COLORS) each step once per tick even when the lists have different lengths.
__p_icon() {
    __p_icon=${PROMPT_ICONS[$1 % ${#PROMPT_ICONS[@]}]}
    __p_icon_colored="${__p_c[${PROMPT_ICON_COLORS[$1 % ${#PROMPT_ICON_COLORS[@]}]}]}$__p_icon$__p_rs"
}

__p_line1() {  # $1 = frame counter -> sets __p_l1_plain and __p_l1_colored
    __p_icon "$1"
    # stats are pushed to the right edge (one column of margin) and only shown when they fit
    local left="╭─ $__p_icon $__p_path$__p_git_plain" pad   # text icons: one column per character
    local sp=$__p_stats_plain sc=$__p_stats_colored
    # nothing until cpu has its second sample: a partial (shorter) line could fit in a narrow window
    # and then vanish once the full line arrives
    [[ $sp == *cpu* ]] || { sp=; sc=; }
    local n=$(( ${COLUMNS:-80} - 1 - ${#left} - ${#sp} ))
    if (( n < 0 )) || [[ -z $sp ]]; then sp=; sc=; n=0; fi   # no stats: no padding either
    printf -v pad '%*s' "$n" ''
    __p_l1_plain="$left$pad$sp"
    __p_l1_colored="${__p_c[gray]}╭─$__p_rs $__p_icon_colored ${__p_c[blue]}$__p_path$__p_rs$__p_git_colored$pad$sc"
}

# Background animator: moves the icon every PROMPT_ICON_MS and, every PROMPT_REFRESH_SECONDS,
# refreshes git and stats and redraws line 1 when it changed. It draws relative to the cursor
# (save, move up, write, restore), so it only runs while the input is on one row (see bind below).
__p_animate() {
    local shell=$1 rows=$2 key="$__p_git_plain|$__p_stats_plain" frame=$__p_frame tick=0
    local sleep_s every
    printf -v sleep_s '%d.%03d' $(( PROMPT_ICON_MS / 1000 )) $(( PROMPT_ICON_MS % 1000 ))
    every=$(( (PROMPT_REFRESH_SECONDS * 1000 + PROMPT_ICON_MS / 2) / PROMPT_ICON_MS )); (( every < 1 )) && every=1
    __p_sample   # first sample: cpu and network need a previous reading
    while kill -0 "$shell" 2>/dev/null; do
        sleep "$sleep_s"
        (( frame++ ))
        if (( ++tick % every == 0 )); then
            __p_sample; __p_git
            printf '%s\n%s\n' "$__p_stats_plain" "$__p_stats_colored" > "$__p_state"
            __p_line1 "$frame"
            if [[ "$__p_git_plain|$__p_stats_plain" != "$key" ]] &&
               (( (${#__p_l1_plain} + COLUMNS - 1) / COLUMNS == rows )); then
                key="$__p_git_plain|$__p_stats_plain"
                printf '\e7\e[%dA\r%s\e[K\e8' "$rows" "$__p_l1_colored" || exit 0
                continue
            fi
        fi
        __p_icon "$frame"
        printf '\e7\e[%dA\e[4G%s\e8' "$rows" "$__p_icon_colored" || exit 0
    done
}

__p_stop() { [[ -n $__p_pid ]] && kill "$__p_pid" 2>/dev/null; __p_pid=; }

__p_prompt() {
    local ok=$?   # must be first
    __p_stop
    (( __p_frame++ ))
    __p_path=${PWD/#$HOME/\~}
    __p_git
    __p_stats_plain=; __p_stats_colored=
    [[ -r $__p_state ]] && { IFS= read -r __p_stats_plain; IFS= read -r __p_stats_colored; } < "$__p_state"
    __p_line1 "$__p_frame"
    local arrow=${__p_c[green]}; (( ok )) && arrow=${__p_c[red]}
    # line 1 comes from a variable (never re-parsed, so odd folder or branch names are safe);
    # readline only measures the last line, so its colors need no \[ \]
    PS1='${__p_l1_colored}\n\['"${__p_c[gray]}"'\]╰─\['"$__p_rs$arrow"'\]❯\['"$__p_rs"'\] '
    if (( PROMPT_ANIMATE )) && [[ -t 1 ]]; then
        local rows=$(( (${#__p_l1_plain} + ${COLUMNS:-80} - 1) / ${COLUMNS:-80} ))
        __p_pid=$(__p_animate $$ "$rows" </dev/null >/dev/tty 2>/dev/null & echo $!)
    fi
}

# sourcing this file again (source ~/.bashrc) must not add the hook twice
[[ $PROMPT_COMMAND == *__p_prompt* ]] || PROMPT_COMMAND="__p_prompt${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
trap '__p_stop; rm -f "$__p_state"' EXIT

# Space stops the animator once the input is half a row long, before it can wrap: past that the
# cursor is no longer on the input's first row and the relative drawing would land on the wrong one.
__p_space() {
    READLINE_LINE="${READLINE_LINE:0:READLINE_POINT} ${READLINE_LINE:READLINE_POINT}"
    (( READLINE_POINT++ ))
    (( ${#READLINE_LINE} * 2 >= ${COLUMNS:-80} )) && __p_stop
}

# Enter stops the animator before the command runs, so it never writes into command output.
# A paste stops it first too (pastes are often long), then reads the pasted text as usual.
# Long input wraps onto more rows, so a long command stays whole on screen and when copied.
bind -x '"\C-x\C-p": __p_stop'
bind '"\C-m": "\C-x\C-p\C-j"'
bind '"\C-x\C-b": bracketed-paste-begin'
bind '"\e[200~": "\C-x\C-p\C-x\C-b"'
bind -x '" ": __p_space'
bind 'set horizontal-scroll-mode off'
