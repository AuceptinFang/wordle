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
NC='\033[0m' # No Color
BOLD='\033[1m'

# 游戏配置
WORDS_FILE="words.txt"
MAX_TRIES=6
WORD_LENGTH=5
TARGET_ROUNDS=100

# 检查词库文件
if [[ ! -f "$WORDS_FILE" ]]; then
    echo -e "${RED}错误: 找不到词库文件 $WORDS_FILE${NC}"
    exit 1
fi

# 读取词库
mapfile -t WORD_LIST < "$WORDS_FILE"
TOTAL_WORDS=${#WORD_LIST[@]}

if [[ $TOTAL_WORDS -eq 0 ]]; then
    echo -e "${RED}错误: 词库文件为空${NC}"
    exit 1
fi

# 游戏统计
wins=0
total_games=0

# 清屏函数
clear_screen() {
    clear
}

# 打印游戏标题
print_title() {
    echo -e "${BOLD}${CYAN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                        🎯 WORDLE 游戏 🎯                    ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# 打印游戏规则
print_rules() {
    echo -e "${WHITE}${BOLD}游戏规则:${NC}"
    echo -e "${GRAY}• 你有 ${YELLOW}6次${GRAY} 机会猜一个 ${YELLOW}5字母${GRAY} 单词${NC}"
    echo -e "${GRAY}• 每次猜测必须是词库中的合法5字母单词${NC}"
    echo -e "${GRAY}• 符号含义:${NC}"
    echo -e "  ${GREEN}${BOLD}O${NC} ${GRAY}- 字母正确且位置正确${NC}"
    echo -e "  ${YELLOW}${BOLD}-${NC} ${GRAY}- 字母正确但位置错误${NC}"
    echo -e "  ${RED}${BOLD}X${NC} ${GRAY}- 字母不在单词中${NC}"
    echo -e "${PURPLE}${BOLD}目标: 赢得 $TARGET_ROUNDS 轮游戏获得flag!${NC}"
    echo -e "${GRAY}词库包含 ${CYAN}$TOTAL_WORDS${GRAY} 个合法单词${NC}"
    echo
}

# 打印当前状态
print_status() {
    local round=$1
    local try=$2
    echo -e "${BLUE}${BOLD}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${WHITE}${BOLD}轮次 $round/$TARGET_ROUNDS | 尝试 $try/$MAX_TRIES | 胜利: ${GREEN}$wins${WHITE}/${total_games}${NC}"
    echo -e "${BLUE}${BOLD}═══════════════════════════════════════════════════════════════${NC}"
    echo
}

# 验证输入
validate_input() {
    local input=$1
    
    # 检查长度
    if [[ ${#input} -ne $WORD_LENGTH ]]; then
        echo -e "${RED}${BOLD}❌ 错误的单词长度! 需要 $WORD_LENGTH 个字母${NC}"
        return 1
    fi
    
    # 检查是否只包含字母
    if [[ ! "$input" =~ ^[A-Za-z]+$ ]]; then
        echo -e "${RED}${BOLD}❌ 只能包含字母!${NC}"
        return 1
    fi
    
    # 转换为大写进行比较
    local input_upper=$(echo "$input" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n')
    
    # 检查是否是词库中的合法单词
    local is_valid=false
    for word in "${WORD_LIST[@]}"; do
        local word_clean=$(echo "$word" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n')
        if [[ "$input_upper" == "$word_clean" ]]; then
            is_valid=true
            break
        fi
    done
    
    if [[ "$is_valid" == false ]]; then
        echo -e "${RED}${BOLD}❌ 不是合法单词! 请输入词库中的有效单词${NC}"
        return 1
    fi
    
    return 0
}

# 比较猜测和目标单词
compare_words() {
    local guess=$1
    local target=$2
    local result=""
    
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
    declare -a result_array
    for ((i=0; i<${#guess}; i++)); do
        guess_char="${guess:$i:1}"
        target_char="${target:$i:1}"
        
        if [[ "$guess_char" == "$target_char" ]]; then
            result_array[$i]="${GREEN}${BOLD}O${NC}"
            ((target_chars[$guess_char]--))
        else
            result_array[$i]="?"
        fi
    done
    
    # 第二遍：处理错误位置的字母
    for ((i=0; i<${#guess}; i++)); do
        if [[ "${result_array[$i]}" == "?" ]]; then
            guess_char="${guess:$i:1}"
            if [[ ${target_chars[$guess_char]} -gt 0 ]]; then
                result_array[$i]="${YELLOW}${BOLD}-${NC}"
                ((target_chars[$guess_char]--))
            else
                result_array[$i]="${RED}${BOLD}X${NC}"
            fi
        fi
    done
    
    # 构建结果字符串
    for element in "${result_array[@]}"; do
        result+="$element"
    done
    
    echo -e "$result"
}

# 打印美化的猜测历史
print_guess_history() {
    local -n guesses_ref=$1
    local -n results_ref=$2
    
    echo -e "${WHITE}${BOLD}猜测历史:${NC}"
    echo -e "${GRAY}┌─────────┬─────────────────┐${NC}"
    echo -e "${GRAY}│  猜测   │      结果       │${NC}"
    echo -e "${GRAY}├─────────┼─────────────────┤${NC}"
    
    for ((i=0; i<${#guesses_ref[@]}; i++)); do
        printf "${GRAY}│${NC} ${WHITE}%-7s${NC} ${GRAY}│${NC} %-15s ${GRAY}│${NC}\n" "${guesses_ref[$i]}" "${results_ref[$i]}"
    done
    
    echo -e "${GRAY}└─────────┴─────────────────┘${NC}"
    echo
}

# 单轮游戏
play_round() {
    local round=$1
    local target_word="${WORD_LIST[$((RANDOM % TOTAL_WORDS))]}"
    target_word=$(echo "$target_word" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n')
    
    local guesses=()
    local results=()
    local won=false
    
    for ((try=1; try<=MAX_TRIES; try++)); do
        clear_screen
        print_title
        print_rules
        print_status "$round" "$try"
        
        # 显示猜测历史
        if [[ ${#guesses[@]} -gt 0 ]]; then
            print_guess_history guesses results
        fi
        
        # 获取用户输入
        echo -e "${CYAN}${BOLD}请输入你的猜测:${NC}"
        printf "${WHITE}> ${NC}"
        read -r user_guess
        
        # 验证输入
        if ! validate_input "$user_guess"; then
            echo -e "${RED}按任意键继续...${NC}"
            read -n 1
            ((try--))
            continue
        fi
        
        # 转换为大写
        user_guess=$(echo "$user_guess" | tr '[:lower:]' '[:upper:]')
        
        # 比较并显示结果
        result=$(compare_words "$user_guess" "$target_word")
        
        guesses+=("$user_guess")
        results+=("$result")
        
        # 检查是否获胜
        if [[ "$user_guess" == "$target_word" ]]; then
            won=true
            break
        fi
    done
    
    # 显示最终结果
    clear_screen
    print_title
    print_guess_history guesses results
    
    if [[ "$won" == true ]]; then
        echo -e "${GREEN}${BOLD}🎉 恭喜! 你猜对了! 🎉${NC}"
        echo -e "${GREEN}${BOLD}答案是: $target_word${NC}"
        ((wins++))
    else
        echo -e "${RED}${BOLD}😞 很遗憾，你没有猜对${NC}"
        echo -e "${RED}${BOLD}正确答案是: $target_word${NC}"
    fi
    
    ((total_games++))
    
    echo
    echo -e "${BLUE}${BOLD}当前进度: $wins/$TARGET_ROUNDS 胜利${NC}"
    
    if [[ $wins -ge $TARGET_ROUNDS ]]; then
        echo
        echo -e "${PURPLE}${BOLD}🏆 恭喜! 你已经赢得了 $TARGET_ROUNDS 轮游戏! 🏆${NC}"
        echo -e "${YELLOW}${BOLD}🚩 这是你的flag: WORDLE_MASTER_$(date +%Y%m%d)_${wins}WINS 🚩${NC}"
        return 1
    fi
    
    echo
    echo -e "${GRAY}按任意键继续下一轮...${NC}"
    read -n 1
    return 0
}

# 主游戏循环
main() {
    clear_screen
    print_title
    
    echo -e "${WHITE}${BOLD}欢迎来到 Wordle 游戏!${NC}"
    echo
    print_rules
    echo -e "${GRAY}按任意键开始游戏...${NC}"
    read -n 1
    
    local round=1
    
    while true; do
        if ! play_round "$round"; then
            break
        fi
        ((round++))
    done
    
    echo
    echo -e "${CYAN}${BOLD}感谢游玩! 再见! 👋${NC}"
}

# 启动游戏
main