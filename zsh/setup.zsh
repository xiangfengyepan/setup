# Terminal setup for zsh (the macOS default shell; works on Linux too): theme, icon ls,
# animated two-line prompt with git and system stats.
# Load it from ~/.zshrc:  source ~/.xf-setup/zsh/setup.zsh

[[ -o interactive ]] || return 0

# Colors, icons and speeds live in config.zsh next to this file (%x = the file being sourced).
source "${${(%):-%x}:A:h}/config.zsh"

zmodload zsh/datetime 2>/dev/null          # EPOCHREALTIME, for network rates
zmodload -F zsh/stat b:zstat 2>/dev/null    # file sizes for tree -h
zmodload zsh/zselect 2>/dev/null && __p_zselect=1   # sleep without starting a process every tick

# ---------------------------------------------------------------------------
# Theme: one palette (THEME_RGB in config.zsh) for the prompt, ls and gcc
# ---------------------------------------------------------------------------
typeset -gA __p_c
() {
    emulate -L zsh
    local k x
    for k in ${(k)THEME_RGB}; do __p_c[$k]=$'\e[38;2;'"${THEME_RGB[$k]}m"; done
    # GNU ls --color (Linux, or coreutils on macOS) and gcc / make errors
    LS_COLORS="di=1;38;2;${THEME_RGB[blue]}:ln=38;2;${THEME_RGB[cyan]}:ex=38;2;${THEME_RGB[green]}"
    for x in c h cpp hpp java py js ts sh zsh ps1; do LS_COLORS+=":*.$x=38;2;${THEME_RGB[yellow]}"; done
    for x in zip tar gz tgz 7z rar; do LS_COLORS+=":*.$x=38;2;${THEME_RGB[red]}"; done
    for x in o obj class log; do LS_COLORS+=":*.$x=38;2;${THEME_RGB[gray]}"; done
}
__p_rs=$'\e[0m'
export LS_COLORS
export GCC_COLORS="error=01;38;2;${THEME_RGB[red]}:warning=01;38;2;${THEME_RGB[yellow]}:note=01;38;2;${THEME_RGB[cyan]}:caret=01;38;2;${THEME_RGB[green]}:locus=38;2;${THEME_RGB[blue]}:quote=38;2;${THEME_RGB[magenta]}"
# The macOS (BSD) ls ignores LS_COLORS: it reads CLICOLOR and LSCOLORS, which only know the 8 basic
# colors. Folders bold blue, links cyan, programs green.
export CLICOLOR=1 LSCOLORS=Exgxxxxxcxxxxxxxxxxxxx
# the real ls: GNU takes --color=auto, BSD (macOS) takes -G
if command ls --color=auto -d . >/dev/null 2>&1; then __p_ls_color=(--color=auto); else __p_ls_color=(-G); fi

# ---------------------------------------------------------------------------
# ls: minimal grid of "icon name" for a plain `ls` or `ls <dir>` on the terminal.
# Options (ls -l, ls -a...), several paths or pipes use the real ls.
# ---------------------------------------------------------------------------
__p_file_style() {  # $1 = path -> sets __icon and __color
    emulate -L zsh
    local n=${${1:t}:l}
    __color=''
    if [[ -L $1 ]]; then __icon='🔗'; __color=${__p_c[cyan]}; return; fi
    if [[ -d $1 ]]; then __icon='📁'; __color=$'\e[1m'${__p_c[blue]}; return; fi
    case $n in
        (makefile|cmakelists.txt) __icon='🔨' ;;
        (.gitignore|.gitattributes) __icon='🌿' ;;
        (*.c|*.h|*.cpp|*.hpp|*.js|*.ts|*.sh|*.zsh|*.ps1|*.psm1|*.psd1) __icon='📜'; __color=${__p_c[yellow]} ;;
        (*.java|*.jar) __icon='☕'; __color=${__p_c[yellow]} ;;
        (*.py) __icon='🐍'; __color=${__p_c[yellow]} ;;
        (*.zip|*.tar|*.gz|*.tgz|*.7z|*.rar) __icon='📦'; __color=${__p_c[red]} ;;
        (*.png|*.jpg|*.jpeg|*.gif|*.svg|*.ico) __icon='🎨' ;;
        (*.pdf) __icon='📕' ;;
        (*.xlsx|*.csv) __icon='📊' ;;
        (*.json|*.yml|*.yaml|*.xml|*.toml|*.ini) __icon='🔧' ;;
        (*.o|*.obj|*.class|*.log) __icon='🧩'; __color=${__p_c[gray]} ;;
        (*) if [[ -x $1 ]]; then __icon='🚀'; __color=${__p_c[green]}; else __icon='📄'; fi ;;
    esac
}

# oh-my-zsh and many .zshrc files alias ls; the alias would hide these functions.
unalias ls tree 2>/dev/null

function ls {
    emulate -L zsh
    if [[ ! -t 1 || $# -gt 1 || $1 == -* || ( $# -eq 1 && ! -d $1 ) ]]; then
        command ls $__p_ls_color "$@"; return
    fi
    local dir=${1:-.} f name __icon __color max=0 i
    local -a dirs files cells lens
    for f in $dir/*(N); do if [[ -d $f ]]; then dirs+=($f); else files+=($f); fi; done
    for f in $dirs $files; do
        __p_file_style $f
        name=${f:t}
        cells+=("$__icon $__color$name$__p_rs")
        lens+=($(( ${#name} + 3 )))   # emoji is 2 columns wide, plus a space
        (( ${#name} + 3 > max )) && max=$(( ${#name} + 3 ))
    done
    (( $#cells )) || return 0
    local width=$(( max + 2 )) cols=$(( ${COLUMNS:-80} / (max + 2) ))
    (( cols < 1 )) && cols=1
    for i in {1..$#cells}; do
        if (( i % cols == 0 || i == $#cells )); then print -r -- $cells[i]
        else printf '%s%*s' "$cells[i]" $(( width - lens[i] )) ''; fi
    done
}

# tree: folders and files as a tree, with the same icons and colors as ls. Folders first; hidden files only with -a.
#   tree [dir] [-L depth] [-a] [-d] [-h]      other options, or output to a pipe, use the real tree when installed
function tree {
    emulate -L zsh
    local dir=. arg k root
    local -a split
    __p_tree_depth=999999 __p_tree_all=0 __p_tree_dirsonly=0 __p_tree_size=0
    # combined short flags work like ls: -dha -> -d -h -a, -aL 2 -> -a -L 2
    for arg in "$@"; do
        if [[ $arg =~ '^-[a-zA-Z]{2,}$' ]]; then
            for (( k = 2; k <= $#arg; k++ )); do split+=("-$arg[k]"); done
        else
            split+=("$arg")
        fi
    done
    set -- "${split[@]}"
    for arg in "$@"; do
        case $arg in (-L|-L[0-9]*|-a|-d|-h|--help|[0-9]*) ;; (-*) command tree "$@"; return ;; esac
    done
    # whence -p: only a real tree program counts (not this function)
    if [[ ! -t 1 ]] && whence -p tree >/dev/null; then command tree "$@"; return; fi
    while (( $# )); do
        case $1 in
            (-L) __p_tree_depth=${2:-999999}; shift; (( $# )) && shift ;;
            (-L[0-9]*) __p_tree_depth=${1#-L}; shift ;;
            (-a) __p_tree_all=1; shift ;;
            (-d) __p_tree_dirsonly=1; shift ;;
            (-h) __p_tree_size=1; shift ;;
            (--help)
                print -l 'tree [folder] [-L depth] [-a] [-d] [-h]' \
                    '  -L n  only n levels deep        -a  include hidden files' \
                    '  -d    folders only              -h  file sizes (4.2K, 12M)' \
                    'Other options, or output to a pipe, run the system tree program.'
                return ;;
            (*) dir=$1; shift ;;
        esac
    done
    [[ -d $dir ]] || { print -u2 -r -- "tree: $dir: not a folder"; return 1; }
    __p_tree_dirs=0 __p_tree_files=0
    __p_file_style $dir
    root=${dir:A:t}; [[ -n $root ]] || root=/
    print -r -- "$__icon $__color$root$__p_rs"
    __p_tree $dir '' 1
    if (( __p_tree_dirsonly )); then printf '\n%s%d folders%s\n' "$__p_c[gray]" $__p_tree_dirs "$__p_rs"
    else printf '\n%s%d folders, %d files%s\n' "$__p_c[gray]" $__p_tree_dirs $__p_tree_files "$__p_rs"; fi
}
__p_hsize() {  # $1 = bytes -> REPLY in tree -h style: 512, 4.2K, 12M
    emulate -L zsh
    local -a units=(B K M G T)
    local u=2 t
    if (( $1 < 1024 )); then REPLY=$1; return; fi
    t=$(( $1 * 10 / 1024 ))   # tenths of the unit
    while (( t >= 10240 && u < 5 )); do t=$(( t / 1024 )); (( u++ )); done
    if (( t < 100 )); then REPLY="$(( t / 10 )).$(( t % 10 ))$units[u]"; else REPLY="$(( (t + 5) / 10 ))$units[u]"; fi
}
__p_tree() {  # $1 = folder, $2 = line prefix, $3 = level
    emulate -L zsh
    local f __icon __color i last branch size
    local -a dirs files items st
    if (( __p_tree_all )); then items=($1/*(ND)); else items=($1/*(N)); fi
    for f in $items; do if [[ -d $f && ! -L $f ]]; then dirs+=($f); else files+=($f); fi; done
    (( __p_tree_dirsonly )) && files=()
    items=($dirs $files)
    for i in {1..$#items}; do
        (( $#items )) || break
        f=$items[i]; last=$(( i == $#items ))
        if (( last )); then branch='└── '; else branch='├── '; fi
        __p_file_style $f
        size=
        if (( __p_tree_size )) && [[ -f $f ]]; then
            if zstat -A st +size -- $f 2>/dev/null; then __p_hsize $st[1]; else __p_hsize $(wc -c < $f); fi
            size="  $__p_c[gray]$REPLY$__p_rs"
        fi
        printf '%s%s%s%s%s %s%s%s%s\n' "$__p_c[gray]" "$2" "$branch" "$__p_rs" "$__icon" "$__color" "${f:t}" "$__p_rs" "$size"
        if [[ -d $f && ! -L $f ]]; then
            (( __p_tree_dirs++ ))
            # links are listed but not followed, so a link loop cannot recurse forever
            if (( $3 < __p_tree_depth )); then
                if (( last )); then __p_tree $f "$2    " $(( $3 + 1 )); else __p_tree $f "$2│   " $(( $3 + 1 )); fi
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
# PROMPT_ANIMATE in config.zsh
__p_default_speed=($PROMPT_ICON_MS $PROMPT_REFRESH_SECONDS)   # what prompt_speed with no arguments goes back to
__p_frame=0
__p_fd=
__p_git_plain= __p_git_colored= __p_stats_plain= __p_stats_colored=
if [[ $OSTYPE == darwin* ]]; then   # fixed machine facts, read once
    __p_ncpu=$(sysctl -n hw.logicalcpu 2>/dev/null); __p_ncpu=${__p_ncpu:-1}
    __p_memsize=$(sysctl -n hw.memsize 2>/dev/null)
fi

prompt_speed() {  # prompt_speed 200 5 -> icon every 200 ms, git and stats every 5 s (from the next prompt)
    PROMPT_ICON_MS=${1:-$__p_default_speed[1]}; PROMPT_REFRESH_SECONDS=${2:-$__p_default_speed[2]}
}
prompt_anim_stop()  { PROMPT_ANIMATE=0; __p_stop; }
prompt_anim_start() { PROMPT_ANIMATE=1; }

# Git summary: branch, ahead/behind the remote, staged / modified / untracked counts.
# Sets __p_git_plain (for width math) and __p_git_colored; both empty outside a repo.
__p_git() {
    emulate -L zsh
    __p_git_plain=; __p_git_colored=
    local out line branch= ahead=0 behind=0 staged=0 modified=0 untracked=0
    local -a ab
    out=$(git status --porcelain=v2 --branch 2>/dev/null) || return 0
    for line in ${(f)out}; do
        case $line in
            ('# branch.head '*) branch=${line#'# branch.head '} ;;
            ('# branch.ab '*) ab=(${=line#'# branch.ab '}); ahead=${ab[1]#+}; behind=${ab[2]#-} ;;
            ([12u]' '*) [[ ${line:2:1} != . ]] && ((staged++)); [[ ${line:3:1} != . ]] && ((modified++)) ;;
            ('? '*) ((untracked++)) ;;
        esac
    done
    __p_git_plain=" ⎇ $branch"; __p_git_colored=" $__p_c[magenta]⎇ $branch$__p_rs"
    local p color sym n
    for p in "cyan ↑ $ahead" "cyan ↓ $behind" "green + $staged" "yellow ~ $modified" "gray ? $untracked"; do
        read -r color sym n <<< "$p"
        (( n )) || continue
        __p_git_plain+=" $sym$n"; __p_git_colored+=" $__p_c[$color]$sym$n$__p_rs"
    done
}

# System stats: cpu / gpu (if any) / ram in %, network down/up in Mbps.
# Linux reads /proc and /sys; macOS uses ps, vm_stat, ioreg and netstat.
# Needs two calls to measure cpu (Linux) and network; previous counters live in the calling process.
__p_net_ifaces() {  # Linux: WiFi interfaces, else the default-route one, else everything but lo. macOS: default route.
    emulate -L zsh
    local d dev
    local -a ifs
    if [[ $OSTYPE == darwin* ]]; then
        dev=$(route -n get default 2>/dev/null | awk '/interface:/ {print $2; exit}')
        print -r -- $dev; return
    fi
    [[ -d /sys/class/net ]] || return 0
    for d in /sys/class/net/*(N); do [[ -d $d/wireless ]] && ifs+=(${d:t}); done
    if (( ! $#ifs )); then
        dev=$(ip route show default 2>/dev/null | awk '{for (i=1;i<NF;i++) if ($i=="dev") {print $(i+1); exit}}')
        [[ -n $dev ]] && ifs=($dev)
    fi
    if (( ! $#ifs )); then for d in /sys/class/net/*(N); do [[ ${d:t} != lo ]] && ifs+=(${d:t}); done; fi
    print -r -- $ifs
}
__p_net_bytes() {  # $1 = interface -> REPLY "rx tx" (bytes since boot)
    emulate -L zsh
    local rx=0 tx=0
    if [[ $OSTYPE == darwin* ]]; then
        # the <Link#n> row has the totals; columns ... Ibytes Opkts Oerrs Obytes Coll, counted from the right
        # because the Address column can be empty
        REPLY=$(netstat -ibn -I $1 2>/dev/null | awk '$3 ~ /^<Link#/ {print $(NF-4), $(NF-1); exit}')
        return
    fi
    read -r rx 2>/dev/null < /sys/class/net/$1/statistics/rx_bytes
    read -r tx 2>/dev/null < /sys/class/net/$1/statistics/tx_bytes
    REPLY="$rx $tx"
}
__p_sample() {
    emulate -L zsh
    __p_stats_plain=; __p_stats_colored=
    local cpu= gpu= ram= label value color f v
    if [[ -r /proc/stat ]]; then
        # cpu: non-idle share of jiffies since the last sample
        local _c user nice sys idle iow irq sirq steal _rest
        read -r _c user nice sys idle iow irq sirq steal _rest < /proc/stat
        local total=$(( user + nice + sys + idle + ${iow:-0} + ${irq:-0} + ${sirq:-0} + ${steal:-0} )) idle_all=$(( idle + ${iow:-0} ))
        if [[ -n $__p_prev_total ]] && (( total > __p_prev_total )); then
            cpu=$(( 100 * ( (total - __p_prev_total) - (idle_all - __p_prev_idle) ) / (total - __p_prev_total) ))
        fi
        __p_prev_total=$total; __p_prev_idle=$idle_all
        # ram: used share (MemAvailable, or MemFree on older kernels)
        local k mem_total= mem_avail= mem_free=
        while read -r k v _; do
            case $k in (MemTotal:) mem_total=$v ;; (MemFree:) mem_free=$v ;; (MemAvailable:) mem_avail=$v ;; esac
        done < /proc/meminfo
        mem_avail=${mem_avail:-$mem_free}
        [[ -n $mem_total && -n $mem_avail ]] && ram=$(( 100 - 100 * mem_avail / mem_total ))
        # gpu: NVIDIA via nvidia-smi, AMD via sysfs; nothing found -> not shown
        if (( $+commands[nvidia-smi] )); then
            gpu=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1); gpu=${gpu//[^0-9]/}
        else
            for f in /sys/class/drm/card*/device/gpu_busy_percent(N); do [[ -r $f ]] && { read -r gpu < $f; break; }; done
        fi
    elif [[ $OSTYPE == darwin* ]]; then
        # cpu: sum of every process's %cpu (100 = one core) over the core count. LC_ALL=C: decimal point, not comma.
        local sum=0.0
        for v in $(LC_ALL=C ps -A -o %cpu= 2>/dev/null); do (( sum += v )); done
        cpu=$(( sum / __p_ncpu )); cpu=${cpu%%.*}; (( cpu > 100 )) && cpu=100
        # ram: app + wired + compressed pages, like Activity Monitor's "Memory Used"
        local line psize=4096 pages=0
        for line in ${(f)"$(vm_stat 2>/dev/null)"}; do
            case $line in
                (*'page size of '*) psize=${${line##*page size of }%% *} ;;
                ('Pages active:'*|'Pages wired down:'*|'Pages occupied by compressor:'*)
                    v=${line##*:}; v=${v//[^0-9]/}; (( pages += v )) ;;
            esac
        done
        [[ -n $__p_memsize ]] && (( __p_memsize > 0 && pages > 0 )) && ram=$(( 100 * pages * psize / __p_memsize ))
        # gpu: Apple Silicon (and some Intel Macs) report it on the IOAccelerator; nothing found -> not shown
        local out; out=$(ioreg -r -d 1 -w 0 -c IOAccelerator 2>/dev/null)
        [[ $out =~ '"Device Utilization %"=([0-9]+)' ]] && gpu=$match[1]
    fi
    for label in cpu gpu ram; do   # items 2 spaces apart: "  cpu 12%  gpu 3%  ram 61%"
        value=${(P)label}; [[ -n $value ]] || continue
        if (( value >= 80 )); then color=$__p_c[red]; elif (( value >= 50 )); then color=$__p_c[yellow]; else color=$__p_c[green]; fi
        __p_stats_plain+="  $label $value%"; __p_stats_colored+="  $__p_c[gray]$label$__p_rs $color$value%$__p_rs"
    done
    # network: bytes*8 per microsecond = Mbit/s (computed in hundredths)
    local i rx=0 tx=0 b
    local -a rt
    local -i now=$(( EPOCHREALTIME * 1000000 ))
    : ${__p_ifaces=$(__p_net_ifaces)}
    [[ -n $__p_ifaces ]] || return 0
    for i in ${=__p_ifaces}; do
        __p_net_bytes $i; rt=(${=REPLY})
        (( rx += ${rt[1]:-0}, tx += ${rt[2]:-0} ))
    done
    if [[ -n $__p_prev_now ]] && (( now > __p_prev_now )); then
        local us=$(( now - __p_prev_now )) down up
        __p_mbps $(( (rx - __p_prev_rx) * 800 / us )); down=$REPLY
        __p_mbps $(( (tx - __p_prev_tx) * 800 / us )); up=$REPLY
        __p_stats_plain+="  net ⇣$down ⇡$up"; __p_stats_colored+="  $__p_c[gray]net$__p_rs $__p_c[cyan]⇣$down ⇡$up$__p_rs"
    fi
    __p_prev_rx=$rx; __p_prev_tx=$tx; __p_prev_now=$now
}
__p_mbps() {  # $1 = hundredths of Mbps -> REPLY "0.04" below 1, "4.2" below 10, "35" above
    emulate -L zsh
    local t=$(( $1 < 0 ? 0 : $1 ))
    if (( t < 100 )); then printf -v REPLY '0.%02d' $t
    elif (( t < 1000 )); then REPLY="$(( t / 100 )).$(( t / 10 % 10 ))"
    else REPLY=$(( t / 100 )); fi
}

# Icon for a frame counter -> __p_icon (plain) and __p_icon_colored. The counter only grows, so icons
# and colors (PROMPT_ICON_COLORS) each step once per tick even when the lists have different lengths.
__p_icon() {
    emulate -L zsh
    __p_icon=$PROMPT_ICONS[$(( $1 % $#PROMPT_ICONS + 1 ))]
    __p_icon_colored="$__p_c[$PROMPT_ICON_COLORS[$(( $1 % $#PROMPT_ICON_COLORS + 1 ))]]$__p_icon$__p_rs"
}

# Prompt text with escape codes inside %{ %} (zero width for zsh) and literal % doubled -> REPLY
__p_zesc() {
    emulate -L zsh
    setopt extendedglob
    local o='%{' c='%}' esc=$'\e'
    REPLY=${1//\%/%%}
    REPLY=${REPLY//(#b)($esc\[[0-9;]#m)/$o$match[1]$c}
}

__p_set_prompt() {  # builds PROMPT from the frame counter, path, git and stats
    emulate -L zsh
    __p_icon $__p_frame
    # stats are pushed to the right edge (one column of margin) and only shown when they fit
    local left="╭─ $__p_icon $__p_path$__p_git_plain" pad   # text icons: one column per character
    local sp=$__p_stats_plain sc=$__p_stats_colored
    # nothing until cpu has its second sample: a partial (shorter) line could fit in a narrow window
    # and then vanish once the full line arrives
    [[ $sp == *cpu* ]] || { sp=; sc=; }
    local n=$(( ${COLUMNS:-80} - 1 - ${#left} - ${#sp} ))
    if (( n < 0 )) || [[ -z $sp ]]; then sp=; sc=; n=0; fi   # no stats: no padding either
    printf -v pad '%*s' $n ''
    __p_zesc "$__p_c[gray]╭─$__p_rs $__p_icon_colored $__p_c[blue]$__p_path$__p_rs$__p_git_colored$pad$sc"
    __p_l1=$REPLY
    local arrow=$__p_c[green]; (( __p_ok )) && arrow=$__p_c[red]
    local l2="%{$__p_c[gray]%}╰─%{$__p_rs$arrow%}❯%{$__p_rs%} "
    # with prompt_subst (oh-my-zsh sets it) line 1 comes from a variable, so a $ or ` in a folder or
    # branch name is never run; without it, it is plain text anyway
    if [[ -o prompt_subst ]]; then PROMPT='${__p_l1}'$'\n'$l2; else PROMPT=$__p_l1$'\n'$l2; fi
}

# Background worker: one line per PROMPT_ICON_MS on stdout, "T" for a plain tick or, every
# PROMPT_REFRESH_SECONDS, "S" with fresh git and stats (tab-separated). The shell reads it through
# zle -F, so zle redraws the prompt itself: no cursor math, and it only happens while waiting for input.
__p_worker() {  # $1 = shell pid
    emulate -L zsh
    local ms=$(( PROMPT_ICON_MS < 10 ? 10 : PROMPT_ICON_MS )) tick=0 every sleep_s t=$'\t'
    printf -v sleep_s '%d.%03d' $(( ms / 1000 )) $(( ms % 1000 ))
    every=$(( (PROMPT_REFRESH_SECONDS * 1000 + ms / 2) / ms )); (( every < 1 )) && every=1
    __p_sample   # first sample: cpu and network need a previous reading
    while kill -0 $1 2>/dev/null; do
        if (( __p_zselect )); then zselect -t $(( ms / 10 )); else sleep $sleep_s; fi
        if (( ++tick % every == 0 )); then
            __p_sample; __p_git
            print -r -- "S$t$__p_git_plain$t$__p_git_colored$t$__p_stats_plain$t$__p_stats_colored" || return
        else
            print T || return   # the shell closed the pipe: stop
        fi
    done
}

__p_on_tick() {  # zle -F widget: $1 = the worker's fd, with a line ready
    emulate -L zsh
    local line
    local -a f
    if ! IFS= read -r -u $1 line; then __p_stop; return; fi
    if [[ $line == S* ]]; then
        f=("${(@ps:\t:)line}")
        __p_git_plain=$f[2] __p_git_colored=$f[3] __p_stats_plain=$f[4] __p_stats_colored=$f[5]
    fi
    (( __p_frame++ ))
    __p_set_prompt
    zle reset-prompt
}
zle -N __p_on_tick

__p_stop() {
    [[ -n $__p_fd ]] || return 0
    zle -F $__p_fd 2>/dev/null
    exec {__p_fd}<&-
    __p_fd=
}

__p_precmd() {
    __p_ok=$?   # must be first
    emulate -L zsh
    __p_stop
    (( __p_frame++ ))
    __p_path=${(%):-%~}
    __p_git
    __p_set_prompt
    if (( PROMPT_ANIMATE )) && [[ -t 1 ]]; then
        exec {__p_fd}< <(__p_worker $$ </dev/null 2>/dev/null)
        zle -F -w $__p_fd __p_on_tick
    fi
}

# add-zsh-hook skips a hook that is already there, so sourcing this file again is safe.
# The worker stops before a command runs, so it never redraws over command output.
autoload -Uz add-zsh-hook
add-zsh-hook precmd __p_precmd
add-zsh-hook preexec __p_stop
add-zsh-hook zshexit __p_stop
