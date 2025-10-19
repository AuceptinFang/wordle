# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
GRAY='\033[0;90m'
NC='\033[0m'
BOLD='\033[1m'
DIM='\033[2m'

# 背景色
BG_GREEN='\033[42m'
BG_YELLOW='\033[43m'
BG_RED='\033[41m'
BG_GRAY='\033[100m'
BG_WHITE='\033[47m'

# 游戏配置
WORDS_FILE_3="words_3.txt"
WORDS_FILE_4="words_4.txt"
WORDS_FILE_5="words_5.txt"
WORDS_FILE_6="words_6.txt"
MAX_TRIES=6
WORD_LENGTH=5  # 默认值，使用自定义5字母词库

# 音效配置
SOUND_ENABLED=true  # 是否启用音效
SOUND_METHOD="beep"  # 音效方法: beep, speaker, aplay, none

# 游戏状态变量
declare -a WORD_LIST
TOTAL_WORDS=0
wins=0
total_games=0

# 当前游戏状态
declare -a game_board
declare -a board_colors
current_row=0
current_col=0

# 提示系统
declare -a hint_revealed  # 记录已经提示过的字母位置
hint_used=false