#!/bin/bash

# ==================== 显示系统 ====================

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
    echo "    ║           (❁'◡'❁)      WORDLE ☆*: .｡. o(≧▽≦)o .｡.:*☆          ║"
    echo "    ╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# 打印菜单标题
print_menu_title() {
    echo -e "${BOLD}${CYAN}"
    echo "    ╔══════════════════════════════════════════════════════════════╗"
    echo "    ║                       🎶 菜单 🎶                               ║"
    echo "    ╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# 打印状态栏
print_status() {
    local try=$1
    echo -e "    ${BLUE}${BOLD}尝试: ${WHITE}$try${BLUE}/${WHITE}$MAX_TRIES${BLUE} | 胜利: ${GREEN}$wins${BLUE}/${WHITE}$total_games${NC}"
    echo
}

# 绘制游戏板
draw_board() {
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

# 显示帮助信息
show_help() {
    echo
    echo -e "    ${WHITE}${BOLD}操作说明:${NC}"
    echo -e "    ${GRAY}• 输入字母自动填入当前位置${NC}"
    echo -e "    ${GRAY}• Backspace 删除字符${NC}"
    echo -e "    ${GRAY}• Enter 提交当前行 (必须是词库中的有效单词)${NC}"
    echo -e "    ${GRAY}• ESC 返回菜单${NC}"
    echo -e "    ${GRAY}• Ctrl+C 退出游戏${NC}"
    echo
    echo -e "    ${WHITE}${BOLD}颜色含义:${NC}"
    echo -e "    ${BG_GREEN}${WHITE}${BOLD} 绿色 ${NC} ${GRAY}- 字母正确且位置正确${NC}"
    echo -e "    ${BG_YELLOW}${WHITE}${BOLD} 黄色 ${NC} ${GRAY}- 字母正确但位置错误${NC}"
    echo -e "    ${BG_GRAY}${WHITE}${BOLD} 灰色 ${NC} ${GRAY}- 字母不在单词中${NC}"
    echo
}