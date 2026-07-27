#!/bin/zsh
                                               # prompt - a minimal, informative zsh theme
# Compatible with miniplug (register via: miniplug theme yourname/prompt)                     #
# Shows: user@host  ~/path (git-branch *)  ❯   # Prompt arrow turns red on the last command's non-zero exit code.                            
# Colors (using zsh color names via %F{}...%f)
__prompt_color_user="cyan"
__prompt_color_path="blue"
__prompt_color_git_clean="green"
__prompt_color_git_dirty="yellow"
__prompt_color_ok="green"
__prompt_color_error="red"                     
# Get current git branch/tag, with a dirty marker if there are uncommitted changes
function __prompt_git_info() {
  local branch dirty

  branch="$(git symbolic-ref --short HEAD 2>/dev/null)" \
    || branch="$(git rev-parse --short HEAD 2>/dev/null)"
                                                 [ -z "$branch" ] && return

  if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
    dirty=" *"                                     printf ' %%F{%s}(%s%s)%%f' "$__prompt_color_git_dirty" "$branch" "$dirty"
  else
    printf ' %%F{%s}(%s)%%f' "$__prompt_color_git_clean" "$branch"
  fi                                           }
                                               # Build the arrow, colored by the exit status of the last command
function __prompt_arrow() {                      if [ "$1" -eq 0 ]; then
    printf '%%F{%s}❯%%f' "$__prompt_color_ok"    else
    printf '%%F{%s}❯%%f' "$__prompt_color_error"
  fi                                           }

# Main prompt builder, invoked fresh before each prompt render                                function __prompt_build() {
  local exit_code=$?                           
  PROMPT='%F{'"$__prompt_color_user"'}%n@%m%f '
  PROMPT+='%F{'"$__prompt_color_path"'}%~%f'     PROMPT+="$(__prompt_git_info)"
  PROMPT+=$'\n'                                  PROMPT+="$(__prompt_arrow "$exit_code") "
}
                                               # Right-hand prompt: current time
RPROMPT='%F{240}%*%f'
                                               # Re-run the builder before every prompt so exit code / git status / cwd stay fresh
autoload -Uz add-zsh-hook
add-zsh-hook precmd __prompt_build

# Enable prompt substitution so %f/%F{} and command substitutions expand
setopt PROMPT_SUBST