# setup

My command-line setup for **PowerShell 7** (Windows), **zsh** (macOS) and **bash** (Linux).

## Install

### PowerShell 7 (Windows)

```powershell
git clone https://github.com/xiangfengyepan/setup.git $HOME\.xf-setup
if (!(Test-Path $PROFILE)) { New-Item -Force $PROFILE | Out-Null }
if (!(Select-String -Quiet -SimpleMatch '.xf-setup' $PROFILE)) { Add-Content $PROFILE "`n. `"$HOME\.xf-setup\powershell\setup.ps1`"" }
. $PROFILE
```

### zsh (macOS)

zsh is the default shell on macOS. `bash/setup.sh` does not work there (it needs bash 4+, macOS ships 3.2), so load the zsh version from `~/.zshrc`:

```zsh
git clone https://github.com/xiangfengyepan/setup.git ~/.xf-setup
grep -qF '.xf-setup/zsh/setup.zsh' ~/.zshrc 2>/dev/null || echo 'source ~/.xf-setup/zsh/setup.zsh' >> ~/.zshrc
source ~/.zshrc
```

It also works with zsh on Linux. The colors use 24-bit RGB: use iTerm2, Ghostty, WezTerm, Kitty, or a Terminal.app that supports true color.

### bash (Linux)

```bash
git clone https://github.com/xiangfengyepan/setup.git ~/.xf-setup
grep -qF '.xf-setup/bash/setup.sh' ~/.bashrc || echo 'source ~/.xf-setup/bash/setup.sh' >> ~/.bashrc
source ~/.bashrc
```

## Animated prompt

![Two-line prompt: moon icon, folder, git status, and live cpu, gpu, ram and network stats on the right](docs/prompt.svg)

### Speed, stop and start

| | PowerShell | bash and zsh |
|---|---|---|
| Icon every 200 ms, git and stats every 5 s | `Set-PromptSpeed 200 5` | `prompt_speed 200 5` |
| Back to the defaults from the config file | `Set-PromptSpeed` | `prompt_speed` |
| Pause the animation and refreshes | `Stop-PromptAnimation` | `prompt_anim_stop` |
| Resume | `Start-PromptAnimation` | `prompt_anim_start` |

## Configuration

Colors, icons and speeds are in one config file per shell, loaded by the setup script. Edit it and open a new terminal.

| | PowerShell (`powershell/config.ps1`) | bash (`bash/config.sh`) and zsh (`zsh/config.zsh`) |
|---|---|---|
| Theme colors | `$ThemeRgb` | `THEME_RGB` |
| Prompt icon set | `$PromptIcons` | `PROMPT_ICONS` |
| Icon color(s), cycled every tick | `$PromptIconColors = @('Yellow')` | `PROMPT_ICON_COLORS=(yellow)` |
| Icon speed (ms) | `$PromptIconMs = 500` | `PROMPT_ICON_MS=500` |
| Git and stats refresh (s) | `$PromptRefreshSeconds = 5` | `PROMPT_REFRESH_SECONDS=5` |
| Animation on/off | — | `PROMPT_ANIMATE=1` |
| `ls` file icons | `$FileIcons` | — |

### Icon sets

Plain-text frames, shown one per tick in the icon color. Every set is ready in the config file as a commented line: comment the active one and uncomment the one you want.

| Set | Frames |
|---|---|
| star (default) | `· ✢ ✱ ✶ ✻ ✽ ✻ ✶ ✱ ✢` |
| moon | `◐ ◓ ◑ ◒` |
| spinner | `⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏` |
| orbit | `⠁ ⠂ ⠄ ⡀ ⢀ ⠠ ⠐ ⠈` |
| arc | `◜ ◠ ◝ ◞ ◡ ◟` |
| clock | `◴ ◷ ◶ ◵` |
| pulse | `▁ ▂ ▃ ▄ ▅ ▆ ▇ █ ▇ ▆ ▅ ▄ ▃ ▂` |
| dice | `⚀ ⚁ ⚂ ⚃ ⚄ ⚅` |
| wave | `▁▃▅▇ ▃▅▇▅ ▅▇▅▃ ▇▅▃▁ ▅▃▁▃ ▃▁▃▅` |
| progress | `▰▱▱▱ ▰▰▱▱ ▰▰▰▱ ▰▰▰▰ ▱▰▰▰ ▱▱▰▰ ▱▱▱▰ ▱▱▱▱` |
| bounce | `●···· ·●··· ··●·· ···●· ····● ···●· ··●·· ·●···` |

You can make your own: any list of frames that all have the same width.

## Uninstall

Remove the `.xf-setup` line from `$PROFILE`, `~/.zshrc` or `~/.bashrc`, delete the `.xf-setup` folder, and open a new terminal.
