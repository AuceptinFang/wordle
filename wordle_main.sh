# 获取脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 加载所有模块
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/word_manager.sh"
source "$SCRIPT_DIR/sound_system.sh"
source "$SCRIPT_DIR/display_system.sh"
source "$SCRIPT_DIR/game_logic.sh"
source "$SCRIPT_DIR/hint_system.sh"
source "$SCRIPT_DIR/input_handler.sh"
source "$SCRIPT_DIR/victory_system.sh"

# 显示主菜单
show_main_menu() {
    clear_screen
    print_menu_title
    
    echo
    echo -e "    ${WHITE}${BOLD}请选择游戏难度:${NC}"
    echo
    echo -e "    ${CYAN}${BOLD}1.${NC} ${WHITE}简单模式 (3字母)${NC}"
    echo -e "    ${CYAN}${BOLD}2.${NC} ${WHITE}普通模式 (4字母)${NC}"
    echo -e "    ${CYAN}${BOLD}3.${NC} ${WHITE}标准模式 (5字母)${NC}"
    echo -e "    ${CYAN}${BOLD}4.${NC} ${WHITE}标准+模式 (6字母)${NC}"
    echo -e "    ${CYAN}${BOLD}5.${NC} ${WHITE}查看词库统计${NC}"
    echo -e "    ${CYAN}${BOLD}6.${NC} ${WHITE}音效设置 $(if [[ "$SOUND_ENABLED" == "true" ]]; then echo "🔊"; else echo "🔇"; fi)${NC}"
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
    echo -e "    ${WHITE}${BOLD}[lib]: 词库统计信息:${NC}"
    echo
    
    local lengths=(3 4 5 6)
    local files=("$WORDS_FILE_3" "$WORDS_FILE_4" "$WORDS_FILE_5" "$WORDS_FILE_6")
    
    for ((i=0; i<${#lengths[@]}; i++)); do
        local length=${lengths[$i]}
        local file=${files[$i]}
        local count=0
        #-f 测试文件是否为普通文件
        if [[ -f "$file" ]]; then
            local temp_words
            # 将文件内容读到数组，-t移除末尾的换行 < "$file"是输入重定向
            mapfile -t temp_words < "$file"
            
            local j
            for j in "${temp_words[@]}"; do
                #跳过注释和空行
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
                    echo -e "    ${GREEN}${BOLD}✅ 已进入3字母单词模式${NC}"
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
                    echo -e "    ${GREEN}${BOLD}✅ 已设置为标准+模式 (6字母)${NC}"
                    echo -e "    ${GRAY}按任意键开始游戏...${NC}"
                    read_char > /dev/null
                    return 0
                fi
                ;;
            "5")
                sound_menu_select
                show_word_stats
                ;;
            "6")
                sound_menu_select
                toggle_sound
                sleep 1
                ;;
            "0")
                sound_menu_select
                echo -e "    ${CYAN}${BOLD} Goodbye ( Q w Q ) ${NC}"
                exit 0
                ;;
            *)
                sound_error
                echo -e "    ${RED}${BOLD}❌ 无效选择! 请输入0-6${NC}"
                echo -e "    ${GRAY}按任意键继续...${NC}"
                read_char > /dev/null
                ;;
        esac
    done
}

# 单局游戏
play_game() {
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
        print_status "$((current_row + 1))"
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
        
        case "$char" in
            # 字母输入
            [a-zA-Z])
                char=$(echo "$char" | tr '[:lower:]' '[:upper:]')
                if add_char "$char"; then
                    sound_key_press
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
                    
                    if [[ ${#current_word} -eq $WORD_LENGTH ]]; then
                        if is_word_valid "$current_word"; then
                            sound_word_complete
                            if validate_and_color_word "$current_word" "$target_word"; then
                                sound_game_win
                                won=true
                                break
                            fi
                            
                            ((current_row++))
                            current_col=0
                        else
                            sound_error
                            clear_current_row
                            message="${RED}${BOLD}❌ 单词不在词库中! 请输入有效单词${NC}"
                        fi
                    else
                        message="${RED}${BOLD}❌ 请输入完整的${WORD_LENGTH}字母单词${NC}"
                    fi
                else
                    message="${RED}${BOLD}❌ 请输入完整的${WORD_LENGTH}字母单词 ($current_col/$WORD_LENGTH)${NC}"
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
                command=$(read_command)
                case "$command" in
                    "hint")
                        if give_hint "$target_word"; then
                            sound_success
                            message="${GREEN}${BOLD}💡 提示已显示！查看游戏板下方${NC}"
                        else
                            sound_error
                            message="${YELLOW}${BOLD}⚠️  所有字母都已提示过了${NC}"
                        fi
                        ;;
                    "CANCEL"|"TIMEOUT"|"")
                        message="${GRAY}命令已取消${NC}"
                        ;;
                    *)
                        sound_error
                        message="${RED}${BOLD}❌ 未知命令: '$command' (请输入 'hint')${NC}"
                        ;;
                esac
                ;;
            # ESC键 - 返回菜单
            "ESC")
                show_cursor
                echo
                echo -e "    ${YELLOW}${BOLD}🔙 返回菜单...${NC}"
                return 2
                ;;
            *)
                ascii_code=$(printf '%d' "'$char" 2>/dev/null || echo "unknown")
                message="${RED}${BOLD}❌ 请输入字母 (a-z) ${NC}"
                ;;
        esac
    done
    
    show_cursor
    
    # 显示最终结果
    clear_screen
    print_title
    print_status "$current_row"
    draw_board
    
    if [[ "$won" == "true" ]]; then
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
    echo -e "    ${BLUE}${BOLD}游戏统计: 胜利 ${GREEN}$wins${BLUE} 次，总共 ${WHITE}$total_games${BLUE} 局${NC}"
    echo
    echo -e "    ${CYAN}${BOLD}选择操作:${NC}"
    echo -e "    ${WHITE}1. 继续下一局${NC}"
    echo -e "    ${WHITE}2. 返回菜单${NC}"
    echo -e "    ${WHITE}0. 退出游戏${NC}"
    printf "    ${CYAN}> ${NC}"
    
    local choice=$(read_char)
    echo
    
    case "$choice" in
        "1"|"")
            return 0  # 继续游戏
            ;;
        "2")
            return 2  # 返回菜单
            ;;
        "0")
            return 1  # 退出游戏
            ;;
        *)
            echo -e "    ${YELLOW}${BOLD}继续下一局...${NC}"
            sleep 1
            return 0
            ;;
    esac
}

# 主程序入口
main() {
    # 检查词库文件
    check_word_files
    
    # 初始化音效系统
    detect_sound_method
    
    # 设置终端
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
    echo -e "    ${GRAY}猜出隐藏的单词，每次猜测后会显示字母的正确性${NC}"
    echo
    echo -e "    ${GRAY}按任意键进入菜单...${NC}"
    read_char > /dev/null
    
    # 显示菜单
    menu_loop
    
    # 主游戏循环
    while true; do
        play_game
        local exit_code=$?
        case $exit_code in
            0)
                # 继续下一局
                continue
                ;;
            1)
                # 退出游戏
                break
                ;;
            2)
                # 返回菜单
                menu_loop
                ;;
            *)
                break
                ;;
        esac
    done
    
    echo
    echo -e "    ${CYAN}${BOLD}感谢游玩! 再见! ༼ つ ◕_◕ ༽つ${NC}"
    
    # 恢复终端设置
    stty echo 2>/dev/null || true
    show_cursor
}

# 启动游戏
main "$@"