#!/bin/bash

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
TARGET_ROUNDS=100

# 音效配置
SOUND_ENABLED=true  # 是否启用音效
SOUND_METHOD="beep"  # 音效方法: beep, speaker, aplay, none

# 检查词库文件
check_word_files() {
    local missing_files=()
    
    if [[ ! -f "$WORDS_FILE_3" ]]; then
        missing_files+=("$WORDS_FILE_3")
    fi
    if [[ ! -f "$WORDS_FILE_4" ]]; then
        missing_files+=("$WORDS_FILE_4")
    fi
    if [[ ! -f "$WORDS_FILE_5" ]]; then
        missing_files+=("$WORDS_FILE_5")
    fi
    if [[ ! -f "$WORDS_FILE_6" ]]; then
        missing_files+=("$WORDS_FILE_6")
    fi
    
    if [[ ${#missing_files[@]} -gt 0 ]]; then
        echo -e "${RED}错误: 找不到以下词库文件:${NC}"
        for file in "${missing_files[@]}"; do
            echo -e "${RED}  - $file${NC}"
        done
        exit 1
    fi
}

check_word_files

# 当前游戏词库（根据长度过滤）
declare -a WORD_LIST
TOTAL_WORDS=0

# 胜利
show_victory_animation() {
    local animation_file="victory.txt"
    
    # 检查动画文件是否存在
    if [[ -f "$animation_file" ]]; then
        clear_screen
        echo
        # 逐行显示动画，添加颜色效果
        while IFS= read -r line || [[ -n "$line" ]]; do
            # 为不同类型的行添加颜色
            if [[ "$line" =~ ██ ]]; then
                # ASCII艺术字用绿色
                echo -e "${GREEN}${BOLD}$line${NC}"
            elif [[ "$line" =~ ░ ]]; then
                # 装饰图案用青色
                echo -e "${CYAN}$line${NC}"
            else
                # 其他文字用蓝色
                echo -e "${BLUE}$line${NC}"
            fi
            # 添加动画效果 - 逐行显示
            sleep 0.1
        done < "$animation_file"
        
        echo
        echo -e "${PURPLE}${BOLD}    🌈 按任意键继续... 🌈${NC}"
        read_char > /dev/null
    else
        # 如果动画文件不存在，显示简单的胜利信息
        echo
        echo -e "${GREEN}${BOLD}    🎉🎉🎉 恭喜你猜对了！ 🎉🎉🎉${NC}"
        echo
        echo -e "${GRAY}按任意键继续...${NC}"
        read_char > /dev/null
    fi
}

# ==================== 音效系统 ====================

# 检测可用的音效方法
detect_sound_method() {
    if command -v paplay >/dev/null 2>&1; then
        SOUND_METHOD="paplay"
    elif command -v aplay >/dev/null 2>&1; then
        SOUND_METHOD="aplay"
    elif command -v afplay >/dev/null 2>&1; then
        SOUND_METHOD="afplay"  # macOS
    elif command -v speaker-test >/dev/null 2>&1; then
        SOUND_METHOD="speaker"
    else
        SOUND_METHOD="beep"
    fi
}

# 播放系统蜂鸣声
play_beep() {
    local frequency=${1:-800}
    local duration=${2:-100}
    
    if [[ "$SOUND_ENABLED" != "true" ]]; then
        return
    fi
    
    case "$SOUND_METHOD" in
        "beep")
            # 使用echo发送BEL字符
            echo -ne '\007' 2>/dev/null
            ;;
        "speaker")
            # 使用speaker-test (需要root权限)
            timeout 0.1s speaker-test -t sine -f "$frequency" >/dev/null 2>&1 &
            ;;
        *)
            # 回退到简单蜂鸣
            echo -ne '\007' 2>/dev/null
            ;;
    esac
}

# 生成音调序列
play_tone_sequence() {
    local -a frequencies=("$@")
    local i
    
    for i in "${frequencies[@]}"; do
        play_beep "$i" 150
        sleep 0.1
    done
}

# 音效类型定义
sound_key_press() {
    play_beep 600 50
}

sound_correct_letter() {
    play_beep 800 100
}

sound_wrong_position() {
    play_beep 600 100
}

sound_wrong_letter() {
    play_beep 400 100
}

sound_word_complete() {
    play_tone_sequence 600 700 800
}

sound_game_win() {
    play_tone_sequence 523 659 784 1047
}

sound_game_lose() {
    play_tone_sequence 400 350 300 250
}

sound_menu_select() {
    play_beep 700 80
}

sound_menu_navigate() {
    play_beep 500 50
}

sound_error() {
    play_beep 300 200
}

sound_success() {
    play_beep 900 150
}

# 音效设置切换
toggle_sound() {
    if [[ "$SOUND_ENABLED" == "true" ]]; then
        SOUND_ENABLED=false
        echo -e "    ${GRAY}🔇 音效已关闭${NC}"
    else
        SOUND_ENABLED=true
        echo -e "    ${GREEN}🔊 音效已开启${NC}"
        sound_success
    fi
}

# 根据单词长度加载对应词库
filter_words_by_length() {
    local length=$1
    WORD_LIST=()
    local words_file=""
    
    # 根据长度选择对应的词库文件
    case $length in
        3)
            words_file="$WORDS_FILE_3"
            ;;
        4)
            words_file="$WORDS_FILE_4"
            ;;
        5)
            words_file="$WORDS_FILE_5"
            ;;
        6)
            words_file="$WORDS_FILE_6"
            ;;
        *)
            echo -e "${RED}错误: 不支持长度为 $length 的单词${NC}"
            return 1
            ;;
    esac
    
    # 检查文件是否存在
    if [[ ! -f "$words_file" ]]; then
        echo -e "${RED}错误: 找不到词库文件 $words_file${NC}"
        return 1
    fi
    
    # 对于大文件，使用更高效的方法
    while IFS= read -r line || [[ -n "$line" ]]; do
        # 跳过注释行和空行
        if [[ "$line" =~ ^#.*$ ]] || [[ -z "$line" ]]; then
            continue
        fi
        
        local word=$(echo "$line" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n ')
        if [[ ${#word} -eq $length ]]; then
            WORD_LIST+=("$word")
        fi
    done < "$words_file"
    
    TOTAL_WORDS=${#WORD_LIST[@]}
    
    if [[ $TOTAL_WORDS -eq 0 ]]; then
        echo -e "${RED}错误: 没有找到长度为 $length 的单词${NC}"
        return 1
    fi
    
    return 0
}

# 游戏统计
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

# 初始化游戏板
init_board() {
    game_board=()
    board_colors=()
    current_row=0
    current_col=0
    
    # 初始化提示系统
    hint_revealed=()
    hint_used=false
    for ((i=0; i<WORD_LENGTH; i++)); do
        hint_revealed[$i]=false
    done
    
    for ((i=0; i<MAX_TRIES; i++)); do
        for ((j=0; j<WORD_LENGTH; j++)); do
            game_board[$((i*WORD_LENGTH + j))]=" "
            board_colors[$((i*WORD_LENGTH + j))]="empty"
        done
    done
}

# 清屏并移动光标到顶部
clear_screen() {
    # 使用clear命令 + 清除滚动缓冲区
    clear
    printf '\033[3J'
}

# 隐藏/显示光标
hide_cursor() {
    printf '\033[?25l'
}

show_cursor() {
    printf '\033[?25h'
}

# 打印游戏标题
print_title() {
    echo -e "${BOLD}${CYAN}"
    echo "    ╔══════════════════════════════════════════════════════════════╗"
    echo "    ║                    🎯 WORDLE GUI 游戏 🎯                      ║"
    echo "    ╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# 打印菜单标题
print_menu_title() {
    echo -e "${BOLD}${PURPLE}"
    echo "    ╔══════════════════════════════════════════════════════════════╗"
    echo "    ║                      🎮 游戏菜单 🎮                          ║"
    echo "    ╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# 显示主菜单
show_main_menu() {
    clear_screen
    print_menu_title
    
    echo
    echo -e "    ${WHITE}${BOLD}请选择游戏难度:${NC}"
    echo
    echo -e "    ${CYAN}${BOLD}1.${NC} ${WHITE}简单模式 (3字母单词)${NC}"
    echo -e "    ${CYAN}${BOLD}2.${NC} ${WHITE}普通模式 (4字母单词)${NC}"
    echo -e "    ${CYAN}${BOLD}3.${NC} ${WHITE}标准模式 (5字母单词)${NC}"
    echo -e "    ${CYAN}${BOLD}4.${NC} ${WHITE}困难模式 (6字母单词)${NC}"
    echo -e "    ${CYAN}${BOLD}5.${NC} ${WHITE}自定义长度${NC}"
    echo -e "    ${CYAN}${BOLD}6.${NC} ${WHITE}查看词库统计${NC}"
    echo -e "    ${CYAN}${BOLD}7.${NC} ${WHITE}音效设置 $(if [[ "$SOUND_ENABLED" == "true" ]]; then echo "🔊"; else echo "🔇"; fi)${NC}"
    echo -e "    ${CYAN}${BOLD}0.${NC} ${RED}退出游戏${NC}"
    echo
    echo -e "    ${GRAY}当前设置: ${YELLOW}${WORD_LENGTH}字母${GRAY} | 词库: ${GREEN}${TOTAL_WORDS}个单词${NC}"
    echo
}

# 显示词库统计
show_word_stats() {
    clear_screen
    print_menu_title
    
    echo
    echo -e "    ${WHITE}${BOLD}📊 词库统计信息:${NC}"
    echo
    
    local lengths=(3 4 5 6)
    local files=("$WORDS_FILE_3" "$WORDS_FILE_4" "$WORDS_FILE_5" "$WORDS_FILE_6")
    
    for ((i=0; i<${#lengths[@]}; i++)); do
        local length=${lengths[$i]}
        local file=${files[$i]}
        local count=0
        
        if [[ -f "$file" ]]; then
            local temp_words
            mapfile -t temp_words < "$file"
            
            local j
            for j in "${temp_words[@]}"; do
                if [[ "$j" =~ ^#.*$ ]] || [[ -z "$j" ]]; then
                    continue
                fi
                local word=$(echo "$j" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n ')
                if [[ ${#word} -eq $length ]]; then
                    ((count++))
                fi
            done
        fi
        
        local bar=""
        local bar_length=$((count / 5))  # 每5个单词一个字符
        for ((k=0; k<bar_length && k<20; k++)); do
            bar+="█"
        done
        
        printf "    ${CYAN}%d字母:${NC} ${WHITE}%3d个单词${NC} ${BLUE}%s${NC} ${GRAY}(%s)${NC}\n" "$length" "$count" "$bar" "$(basename "$file")"
    done
    
    echo
    echo -e "    ${GRAY}按任意键返回菜单...${NC}"
    read_char > /dev/null
}

# 自定义单词长度
custom_word_length() {
    clear_screen
    print_menu_title
    
    echo
    echo -e "    ${WHITE}${BOLD}🔧 自定义单词长度:${NC}"
    echo
    echo -e "    ${GRAY}请输入单词长度 (3-10):${NC}"
    printf "    ${CYAN}> ${NC}"
    
    read -r custom_length
    
    # 验证输入
    if [[ ! "$custom_length" =~ ^[0-9]+$ ]] || [[ $custom_length -lt 3 ]] || [[ $custom_length -gt 10 ]]; then
        echo
        echo -e "    ${RED}${BOLD}❌ 无效输入! 请输入3-10之间的数字${NC}"
        echo -e "    ${GRAY}按任意键继续...${NC}"
        read_char > /dev/null
        return 1
    fi
    
    # 检查是否有对应长度的单词
    local test_count=0
    local i
    for i in "${ALL_WORDS[@]}"; do
        if [[ "$i" =~ ^#.*$ ]] || [[ -z "$i" ]]; then
            continue
        fi
        local word=$(echo "$i" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n ')
        if [[ ${#word} -eq $custom_length ]]; then
            ((test_count++))
        fi
    done
    
    if [[ $test_count -eq 0 ]]; then
        echo
        echo -e "    ${RED}${BOLD}❌ 词库中没有长度为 $custom_length 的单词${NC}"
        echo -e "    ${GRAY}按任意键继续...${NC}"
        read_char > /dev/null
        return 1
    fi
    
    WORD_LENGTH=$custom_length
    if filter_words_by_length "$WORD_LENGTH"; then
        echo
        echo -e "    ${GREEN}${BOLD}✅ 成功设置单词长度为 $WORD_LENGTH 字母${NC}"
        echo -e "    ${BLUE}找到 $TOTAL_WORDS 个单词${NC}"
        echo -e "    ${GRAY}按任意键继续...${NC}"
        read_char > /dev/null
        return 0
    else
        return 1
    fi
}

# 打印状态栏
print_status() {
    local round=$1
    local try=$2
    echo -e "    ${BLUE}${BOLD}轮次: ${WHITE}$round${BLUE}/${WHITE}$TARGET_ROUNDS${BLUE} | 尝试: ${WHITE}$try${BLUE}/${WHITE}$MAX_TRIES${BLUE} | 胜利: ${GREEN}$wins${BLUE}/${WHITE}$total_games${NC}"
    echo
}

# 绘制单个字符框
draw_cell() {
    local char=$1
    local color=$2
    local is_current=$3
    
    case $color in
        "correct")
            echo -n -e "${BG_GREEN}${WHITE}${BOLD} $char ${NC}"
            ;;
        "present")
            echo -n -e "${BG_YELLOW}${WHITE}${BOLD} $char ${NC}"
            ;;
        "absent")
            echo -n -e "${BG_GRAY}${WHITE}${BOLD} $char ${NC}"
            ;;
        "current")
            echo -n -e "${BG_WHITE}${GRAY}${BOLD} $char ${NC}"
            ;;
        "filled")
            echo -n -e "${WHITE}${BOLD}┌───┐${NC}"
            echo -n -e "\n    ${WHITE}${BOLD}│ ${CYAN}$char${WHITE} │${NC}"
            echo -n -e "\n    ${WHITE}${BOLD}└───┘${NC}"
            return
            ;;
        *)
            if [[ "$is_current" == "true" ]]; then
                echo -n -e "${WHITE}${BOLD}┌───┐${NC}"
                echo -n -e "\n    ${WHITE}${BOLD}│${CYAN}${BOLD} _ ${WHITE}│${NC}"
                echo -n -e "\n    ${WHITE}${BOLD}└───┘${NC}"
            else
                echo -n -e "${GRAY}┌───┐${NC}"
                echo -n -e "\n    ${GRAY}│   │${NC}"
                echo -n -e "\n    ${GRAY}└───┘${NC}"
            fi
            return
            ;;
    esac
}

# 绘制游戏板
draw_board() {
    echo -e "    ${WHITE}${BOLD}游戏板:${NC}"
    echo
    
    for ((row=0; row<MAX_TRIES; row++)); do
        # 顶部边框
        echo -n "    "
        for ((col=0; col<WORD_LENGTH; col++)); do
            local idx=$((row*WORD_LENGTH + col))
            local char="${game_board[$idx]}"
            local color="${board_colors[$idx]}"
            local is_current="false"
            
            if [[ $row -eq $current_row && $col -eq $current_col && "$color" == "empty" ]]; then
                is_current="true"
            fi
            
            case $color in
                "correct")
                    echo -n -e "${BG_GREEN}${WHITE}${BOLD}┌───┐${NC}"
                    ;;
                "present")
                    echo -n -e "${BG_YELLOW}${WHITE}${BOLD}┌───┐${NC}"
                    ;;
                "absent")
                    echo -n -e "${BG_GRAY}${WHITE}${BOLD}┌───┐${NC}"
                    ;;
                "filled")
                    echo -n -e "${WHITE}${BOLD}┌───┐${NC}"
                    ;;
                *)
                    if [[ "$is_current" == "true" ]]; then
                        echo -n -e "${CYAN}${BOLD}┌───┐${NC}"
                    else
                        echo -n -e "${GRAY}┌───┐${NC}"
                    fi
                    ;;
            esac
            echo -n " "
        done
        echo
        
        # 中间内容
        echo -n "    "
        for ((col=0; col<WORD_LENGTH; col++)); do
            local idx=$((row*WORD_LENGTH + col))
            local char="${game_board[$idx]}"
            local color="${board_colors[$idx]}"
            local is_current="false"
            
            if [[ $row -eq $current_row && $col -eq $current_col && "$color" == "empty" ]]; then
                is_current="true"
            fi
            
            case $color in
                "correct")
                    echo -n -e "${BG_GREEN}${WHITE}${BOLD}│ $char │${NC}"
                    ;;
                "present")
                    echo -n -e "${BG_YELLOW}${WHITE}${BOLD}│ $char │${NC}"
                    ;;
                "absent")
                    echo -n -e "${BG_GRAY}${WHITE}${BOLD}│ $char │${NC}"
                    ;;
                "filled")
                    echo -n -e "${WHITE}${BOLD}│ ${CYAN}$char${WHITE} │${NC}"
                    ;;
                *)
                    if [[ "$is_current" == "true" ]]; then
                        echo -n -e "${CYAN}${BOLD}│ _ │${NC}"
                    else
                        echo -n -e "${GRAY}│   │${NC}"
                    fi
                    ;;
            esac
            echo -n " "
        done
        echo
        
        # 底部边框
        echo -n "    "
        for ((col=0; col<WORD_LENGTH; col++)); do
            local idx=$((row*WORD_LENGTH + col))
            local color="${board_colors[$idx]}"
            local is_current="false"
            
            if [[ $row -eq $current_row && $col -eq $current_col && "$color" == "empty" ]]; then
                is_current="true"
            fi
            
            case $color in
                "correct")
                    echo -n -e "${BG_GREEN}${WHITE}${BOLD}└───┘${NC}"
                    ;;
                "present")
                    echo -n -e "${BG_YELLOW}${WHITE}${BOLD}└───┘${NC}"
                    ;;
                "absent")
                    echo -n -e "${BG_GRAY}${WHITE}${BOLD}└───┘${NC}"
                    ;;
                "filled")
                    echo -n -e "${WHITE}${BOLD}└───┘${NC}"
                    ;;
                *)
                    if [[ "$is_current" == "true" ]]; then
                        echo -n -e "${CYAN}${BOLD}└───┘${NC}"
                    else
                        echo -n -e "${GRAY}└───┘${NC}"
                    fi
                    ;;
            esac
            echo -n " "
        done
        echo
        echo
    done
}

# 添加字符到当前位置
add_char() {
    local char=$1
    
    if [[ $current_col -lt $WORD_LENGTH ]]; then
        local idx=$((current_row*WORD_LENGTH + current_col))
        game_board[$idx]="$char"
        board_colors[$idx]="filled"
        ((current_col++))
        return 0
    fi
    return 1
}

# 删除字符
delete_char() {
    if [[ $current_col -gt 0 ]]; then
        ((current_col--))
        local idx=$((current_row*WORD_LENGTH + current_col))
        game_board[$idx]=" "
        board_colors[$idx]="empty"
        return 0
    fi
    return 1
}

# 获取当前行的单词
get_current_word() {
    local word=""
    for ((i=0; i<WORD_LENGTH; i++)); do
        local idx=$((current_row*WORD_LENGTH + i))
        word+="${game_board[$idx]}"
    done
    echo "$word"
}

# 检查单词是否在词库中
is_word_valid() {
    local word=$1
    word=$(echo "$word" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n ')
    
    local i
    for i in "${WORD_LIST[@]}"; do
        local dict_word=$(echo "$i" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n ')
        if [[ "$word" == "$dict_word" ]]; then
            return 0
        fi
    done
    return 1
}

# 清空当前行
clear_current_row() {
    for ((i=0; i<WORD_LENGTH; i++)); do
        local idx=$((current_row*WORD_LENGTH + i))
        game_board[$idx]=" "
        board_colors[$idx]="empty"
    done
    current_col=0
}

# 验证单词并设置颜色
validate_and_color_word() {
    local guess=$1
    local target=$2
    
    # 转换为大写
    guess=$(echo "$guess" | tr '[:lower:]' '[:upper:]')
    target=$(echo "$target" | tr '[:lower:]' '[:upper:]')
    
    # 创建目标单词的字符计数
    declare -A target_chars
    for ((i=0; i<${#target}; i++)); do
        char="${target:$i:1}"
        ((target_chars[$char]++))
    done
    
    # 第一遍：标记正确位置的字母
    declare -a colors
    for ((i=0; i<WORD_LENGTH; i++)); do
        local idx=$((current_row*WORD_LENGTH + i))
        local guess_char="${guess:$i:1}"
        local target_char="${target:$i:1}"
        
        if [[ "$guess_char" == "$target_char" ]]; then
            colors[$i]="correct"
            board_colors[$idx]="correct"
            ((target_chars[$guess_char]--))
        else
            colors[$i]="unknown"
        fi
    done
    
    # 第二遍：处理错误位置的字母
    for ((i=0; i<WORD_LENGTH; i++)); do
        if [[ "${colors[$i]}" == "unknown" ]]; then
            local idx=$((current_row*WORD_LENGTH + i))
            local guess_char="${guess:$i:1}"
            
            if [[ ${target_chars[$guess_char]} -gt 0 ]]; then
                colors[$i]="present"
                board_colors[$idx]="present"
                ((target_chars[$guess_char]--))
            else
                colors[$i]="absent"
                board_colors[$idx]="absent"
            fi
        fi
    done
    
    # 播放字母反馈音效
    sleep 0.3  # 短暂延迟让用户看到结果
    for ((i=0; i<WORD_LENGTH; i++)); do
        case "${colors[$i]}" in
            "correct")
                sound_correct_letter
                ;;
            "present")
                sound_wrong_position
                ;;
            "absent")
                sound_wrong_letter
                ;;
        esac
        sleep 0.1
    done
    
    # 检查是否完全正确
    if [[ "$guess" == "$target" ]]; then
        return 0
    fi
    return 1
}

# 读取单个字符（无需回车）
read_char() {
    local char
    
    # 使用更可靠的字符读取方式，添加超时防止卡住
    if ! IFS= read -rsn1 -t 30 char 2>/dev/null; then
        # 读取超时或失败，返回ESC
        echo "ESC"
        return
    fi
    
    # 处理回车键的不同编码
    case "$char" in
        $'\n'|$'\r'|$'\x0a'|$'\x0d')
            echo "ENTER"
            return
            ;;
        $'\x1b')
            # ESC序列，可能是箭头键
            read -rsn2 -t 0.1 char2 2>/dev/null || true
            echo "ESC"
            return
            ;;
        '')
            # 空字符，可能是某些终端的回车
            echo "ENTER"
            return
            ;;
    esac
    
    echo "$char"
}

# 显示帮助信息
show_help() {
    echo
    echo -e "    ${WHITE}${BOLD}操作说明:${NC}"
    echo -e "    ${GRAY}• 输入字母自动填入当前位置${NC}"
    echo -e "    ${GRAY}• Backspace 删除字符${NC}"
    echo -e "    ${GRAY}• Enter 提交当前行 (必须是词库中的有效单词)${NC}"
    echo -e "    ${GRAY}• 输入 ${YELLOW}:hint${GRAY} 获得提示 (显示一个正确字母)${NC}"
    echo -e "    ${GRAY}• 无效单词会被清空，不计入尝试次数${NC}"
    echo -e "    ${GRAY}• ESC 返回菜单${NC}"
    echo -e "    ${GRAY}• Ctrl+C 退出游戏${NC}"
    echo
    echo -e "    ${WHITE}${BOLD}颜色含义:${NC}"
    echo -e "    ${BG_GREEN}${WHITE}${BOLD} 绿色 ${NC} ${GRAY}- 字母正确且位置正确${NC}"
    echo -e "    ${BG_YELLOW}${WHITE}${BOLD} 黄色 ${NC} ${GRAY}- 字母正确但位置错误${NC}"
    echo -e "    ${BG_GRAY}${WHITE}${BOLD} 灰色 ${NC} ${GRAY}- 字母不在单词中${NC}"
    echo
}

# ==================== 提示系统 ====================

# 显示提示行（在游戏板下方）
draw_hint_row() {
    local target_word=$1
    echo -e "    ${WHITE}${BOLD}提示:${NC}"
    echo
    
    # 绘制提示行
    echo -n "    "
    for ((i=0; i<WORD_LENGTH; i++)); do
        if [[ "${hint_revealed[$i]}" == "true" ]]; then
            local char="${target_word:$i:1}"
            echo -n -e "${BG_GREEN}${WHITE}${BOLD}┌───┐${NC} "
        else
            echo -n -e "${GRAY}┌───┐${NC} "
        fi
    done
    echo
    
    echo -n "    "
    for ((i=0; i<WORD_LENGTH; i++)); do
        if [[ "${hint_revealed[$i]}" == "true" ]]; then
            local char="${target_word:$i:1}"
            echo -n -e "${BG_GREEN}${WHITE}${BOLD}│ $char │${NC} "
        else
            echo -n -e "${GRAY}│ ? │${NC} "
        fi
    done
    echo
    
    echo -n "    "
    for ((i=0; i<WORD_LENGTH; i++)); do
        if [[ "${hint_revealed[$i]}" == "true" ]]; then
            echo -n -e "${BG_GREEN}${WHITE}${BOLD}└───┘${NC} "
        else
            echo -n -e "${GRAY}└───┘${NC} "
        fi
    done
    echo
    echo
}

# 提供提示 - 随机显示一个未知字母
give_hint() {
    local target_word=$1
    local available_positions=()
    
    # 找到所有未提示的位置
    for ((i=0; i<WORD_LENGTH; i++)); do
        if [[ "${hint_revealed[$i]}" != "true" ]]; then
            available_positions+=($i)
        fi
    done
    
    # 如果还有未提示的位置
    if [[ ${#available_positions[@]} -gt 0 ]]; then
        # 随机选择一个位置
        local random_index=$((RANDOM % ${#available_positions[@]}))
        local position=${available_positions[$random_index]}
        
        # 标记为已提示
        hint_revealed[$position]=true
        hint_used=true
        
        local char="${target_word:$position:1}"
        return 0
    else
        return 1  # 所有字母都已提示
    fi
}

# 读取命令行输入（类似vim的命令模式）
read_command() {
    local command=""
    local char
    
    # 显示光标并移动到新行显示命令提示
    show_cursor
    echo
    printf "${CYAN}${BOLD}命令模式 (输入hint获取提示，ESC取消): ${NC}"
    
    while true; do
        if ! IFS= read -rsn1 -t 30 char 2>/dev/null; then
            echo
            echo "TIMEOUT"
            hide_cursor
            return 1
        fi
        
        case "$char" in
            $'\n'|$'\r'|$'\x0a'|$'\x0d')
                # 回车键，执行命令
                echo
                hide_cursor
                echo "$command"
                return 0
                ;;
            $'\x7f'|$'\b'|$'\177')
                # 退格键
                if [[ ${#command} -gt 0 ]]; then
                    command="${command%?}"
                    printf "\b \b"
                fi
                ;;
            $'\x1b')
                # ESC键，取消命令
                echo
                hide_cursor
                echo "CANCEL"
                return 1
                ;;
            *)
                # 普通字符
                if [[ -n "$char" && "$char" =~ [a-zA-Z] ]]; then
                    command+="$char"
                    printf "$char"
                fi
                ;;
        esac
    done
}

# 单轮游戏
play_round() {
    local round=$1
    local target_word="${WORD_LIST[$((RANDOM % TOTAL_WORDS))]}"
    target_word=$(echo "$target_word" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n')
    
    init_board
    local won=false
    local message=""
    
    # 开始游戏前清屏
    clear_screen
    hide_cursor
    
    while [[ $current_row -lt $MAX_TRIES ]]; do
        clear_screen
        print_title
        print_status "$round" "$((current_row + 1))"
        draw_board
        
        # 显示提示行（如果有提示）
        if [[ "$hint_used" == "true" ]]; then
            draw_hint_row "$target_word"
        fi
        
        show_help
        
        if [[ -n "$message" ]]; then
            echo -e "    ${message}"
            message=""
        fi
        
        echo -e "    ${CYAN}${BOLD}请输入字母 (当前位置: $((current_col + 1))/$WORD_LENGTH):${NC}"
        
        # 读取用户输入
        char=$(read_char)
        
        # 调试信息（可选）
        # echo "Debug: char='$char' ascii=$(printf '%d' "'$char")" >&2
        
        case "$char" in
            # 字母输入
            [a-zA-Z])
                char=$(echo "$char" | tr '[:lower:]' '[:upper:]')
                if add_char "$char"; then
                    sound_key_press
                    # 字符添加成功，重绘界面
                    continue
                else
                    sound_error
                    message="${RED}${BOLD}❌ 当前行已满，请按Enter提交${NC}"
                fi
                ;;
            # 回车键 - 提交当前行
            "ENTER")
                if [[ $current_col -eq $WORD_LENGTH ]]; then
                    current_word=$(get_current_word)
                    
                    # 验证单词长度
                    if [[ ${#current_word} -eq $WORD_LENGTH ]]; then
                        # 检查单词是否在词库中
                        if is_word_valid "$current_word"; then
                            sound_word_complete
                            # 验证并着色
                            if validate_and_color_word "$current_word" "$target_word"; then
                                sound_game_win
                                won=true
                                break
                            fi
                            
                            # 移动到下一行
                            ((current_row++))
                            current_col=0
                        else
                            # 单词不在词库中，清空当前行
                            sound_error
                            clear_current_row
                            message="${RED}${BOLD}❌ 单词不在词库中! 请输入有效单词${NC}"
                        fi
                    else
                        message="${RED}${BOLD}❌ 请输入完整的5字母单词${NC}"
                    fi
                else
                    message="${RED}${BOLD}❌ 请输入完整的5字母单词 ($current_col/$WORD_LENGTH)${NC}"
                fi
                ;;
            # 退格键
            $'\177'|$'\b'|$'\x7f')
                if delete_char; then
                    sound_key_press
                    continue
                else
                    sound_error
                    message="${YELLOW}${BOLD}⚠️  已经在行首${NC}"
                fi
                ;;
            # Ctrl+C
            $'\003')
                show_cursor
                echo
                echo -e "${CYAN}${BOLD}游戏已退出，再见！${NC}"
                exit 0
                ;;
            # 冒号 - 进入命令模式
            ":")
                # 读取命令
                command=$(read_command)
                case "$command" in
                    "hint")
                        if give_hint "$target_word"; then
                            sound_success
                            message="${GREEN}${BOLD}💡 提示已显示！${NC}"
                        else
                            sound_error
                            message="${YELLOW}${BOLD}⚠️  所有字母都已提示过了${NC}"
                        fi
                        ;;
                    "CANCEL"|"TIMEOUT")
                        message="${GRAY}命令已取消${NC}"
                        ;;
                    *)
                        sound_error
                        message="${RED}${BOLD}❌ 未知命令: $command${NC}"
                        ;;
                esac
                ;;
            # ESC键 - 返回菜单
            "ESC")
                show_cursor
                echo
                echo -e "    ${YELLOW}${BOLD}🔙 返回菜单...${NC}"
                return 2  # 返回特殊值表示返回菜单
                ;;
            *)
                # 显示字符的ASCII码以便调试
                ascii_code=$(printf '%d' "'$char" 2>/dev/null || echo "unknown")
                message="${RED}${BOLD}❌ 请输入字母 (a-z) [按键码: $ascii_code]${NC}"
                ;;
        esac
    done
    
    show_cursor
    
    # 显示最终结果
    clear_screen
    print_title
    print_status "$round" "$current_row"
    draw_board
    
    if [[ "$won" == true ]]; then
        # 显示胜利动画
        show_victory_animation
        echo -e "    ${GREEN}${BOLD}答案是: $target_word${NC}"
        ((wins++))
    else
        sound_game_lose
        echo -e "    ${RED}${BOLD}😞 很遗憾，你没有猜对${NC}"
        echo -e "    ${RED}${BOLD}正确答案是: $target_word${NC}"
    fi
    
    ((total_games++))
    
    echo
    echo -e "    ${BLUE}${BOLD}当前进度: $wins/$TARGET_ROUNDS 胜利${NC}"
    
    if [[ $wins -ge $TARGET_ROUNDS ]]; then
        echo
        echo -e "    ${PURPLE}${BOLD}🏆 恭喜! 你已经赢得了 $TARGET_ROUNDS 轮游戏! 🏆${NC}"
        return 1
    fi
    
    echo
    echo -e "    ${GRAY}按任意键继续下一轮...${NC}"
    read_char > /dev/null
    return 0
}

# 菜单处理循环
menu_loop() {
    while true; do
        show_main_menu
        
        echo -e "    ${CYAN}${BOLD}请选择 (0-7):${NC}"
        printf "    ${WHITE}> ${NC}"
        choice=$(read_char)
        echo
        
        case "$choice" in
            "1")
                sound_menu_select
                WORD_LENGTH=3
                if filter_words_by_length "$WORD_LENGTH"; then
                    sound_success
                    echo -e "    ${GREEN}${BOLD}✅ 已设置为简单模式 (3字母)${NC}"
                    echo -e "    ${GRAY}按任意键开始游戏...${NC}"
                    read_char > /dev/null
                    return 0
                fi
                ;;
            "2")
                sound_menu_select
                WORD_LENGTH=4
                if filter_words_by_length "$WORD_LENGTH"; then
                    sound_success
                    echo -e "    ${GREEN}${BOLD}✅ 已设置为普通模式 (4字母)${NC}"
                    echo -e "    ${GRAY}按任意键开始游戏...${NC}"
                    read_char > /dev/null
                    return 0
                fi
                ;;
            "3")
                sound_menu_select
                WORD_LENGTH=5
                if filter_words_by_length "$WORD_LENGTH"; then
                    sound_success
                    echo -e "    ${GREEN}${BOLD}✅ 已设置为标准模式 (5字母)${NC}"
                    echo -e "    ${GRAY}按任意键开始游戏...${NC}"
                    read_char > /dev/null
                    return 0
                fi
                ;;
            "4")
                sound_menu_select
                WORD_LENGTH=6
                if filter_words_by_length "$WORD_LENGTH"; then
                    sound_success
                    echo -e "    ${GREEN}${BOLD}✅ 已设置为困难模式 (6字母)${NC}"
                    echo -e "    ${GRAY}按任意键开始游戏...${NC}"
                    read_char > /dev/null
                    return 0
                fi
                ;;
            "5")
                sound_menu_select
                if custom_word_length; then
                    return 0
                fi
                ;;
            "6")
                sound_menu_select
                show_word_stats
                ;;
            "7")
                sound_menu_select
                toggle_sound
                sleep 1
                ;;
            "0")
                sound_menu_select
                echo -e "    ${CYAN}${BOLD}感谢游玩! 再见! 👋${NC}"
                exit 0
                ;;
            *)
                sound_error
                echo -e "    ${RED}${BOLD}❌ 无效选择! 请输入0-7${NC}"
                echo -e "    ${GRAY}按任意键继续...${NC}"
                read_char > /dev/null
                ;;
        esac
    done
}

# 主游戏循环
main() {
    # 初始化音效系统
    detect_sound_method
    
    # 设置终端 - 添加错误处理
    if command -v stty >/dev/null 2>&1; then
        stty -echo 2>/dev/null || true
    fi
    trap 'show_cursor; stty echo 2>/dev/null || true; exit' INT TERM EXIT
    
    # 初始化默认词库
    if ! filter_words_by_length "$WORD_LENGTH"; then
        echo -e "${RED}错误: 无法加载默认词库${NC}"
        exit 1
    fi
    
    clear_screen
    print_title
    
    echo -e "    ${WHITE}${BOLD}欢迎来到 Wordle 游戏!${NC}"
    echo
    echo -e "    ${GRAY}支持多种难度${NC}"
    echo
    echo -e "    ${GRAY}按任意键进入菜单...${NC}"
    read_char > /dev/null
    
    # 显示菜单
    menu_loop
    
    local round=1
    
    while true; do
        play_round "$round"
        local exit_code=$?
        case $exit_code in
            0)
                # 正常完成游戏
                ((round++))
                
                # 游戏结束后询问是否继续
                echo
                echo -e "    ${CYAN}${BOLD}选择操作:${NC}"
                echo -e "    ${WHITE}1. 继续下一轮${NC}"
                echo -e "    ${WHITE}2. 返回菜单${NC}"
                echo -e "    ${WHITE}0. 退出游戏${NC}"
                printf "    ${CYAN}> ${NC}"
                continue_choice=$(read_char)
                echo
                
                case "$continue_choice" in
                    "1")
                        continue
                        ;;
                    "2")
                        menu_loop
                        round=1
                        ;;
                    "0")
                        break
                        ;;
                    *)
                        echo -e "    ${YELLOW}${BOLD}继续下一轮...${NC}"
                        ;;
                esac
                ;;
            1)
                # 达到目标轮次，游戏结束
                break
                ;;
            2)
                # ESC返回菜单
                menu_loop
                round=1
                ;;
            *)
                # 其他情况，退出
                break
                ;;
        esac
    done
    
    echo
    echo -e "    ${CYAN}${BOLD}感谢游玩! 再见! 👋${NC}"
    
    # 恢复终端设置
    stty echo
    show_cursor
}

# 启动游戏
main