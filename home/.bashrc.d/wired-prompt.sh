# Wired Pastel prompt (bash puro)
__wired_prompt() {
  local s=$?
  local P='\[\e[38;2;245;169;200m\]' D='\[\e[38;2;110;100;112m\]' F='\[\e[38;2;232;221;230m\]' R='\[\e[38;2;224;96;126m\]' Z='\[\e[0m\]'
  local mark="${P}>${Z}"; [ $s -ne 0 ] && mark="${R}x${Z}"
  local br=""; br=$(git branch --show-current 2>/dev/null) && [ -n "$br" ] && br=" ${D}::${Z} ${P}${br}${Z}"
  PS1="\n${D}[${Z}${P}\u${Z}${D}@wired]${Z} ${F}\w${Z}${br}\n${mark} "
}
PROMPT_COMMAND=__wired_prompt
alias fetch='fastfetch'
alias fetch-box='fastfetch --logo ~/.config/fastfetch/logo.txt --logo-type file'
alias fetch-hd='fastfetch --logo ~/.config/fastfetch/navi.png --logo-type kitty --logo-width 26 --logo-height 13'
