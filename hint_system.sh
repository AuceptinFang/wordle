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

# 读取命令行输入
read_command() {
    local command=""
    
    # 显示光标并移动到新行显示命令提示 (输出到stderr避免被捕获)
    show_cursor >&2
    echo >&2
    echo -e "${CYAN}${BOLD}命令模式 (输入 hint 获取提示，直接回车取消)${NC}" >&2
    printf ":" >&2
    
    # 临时启用终端回显，这样用户可以看到输入
    stty echo 2>/dev/null || true
    
    # 使用简单的read命令读取一行输入
    read -r command
    
    # 恢复终端设置，禁用回显
    stty -echo 2>/dev/null || true
    
    # 隐藏光标
    hide_cursor >&2
    
    # 清理命令，去除空格并转为小写
    command=$(echo "$command" | tr -d ' ' | tr '[:upper:]' '[:lower:]')
    
    # 如果命令为空，返回CANCEL
    if [[ -z "$command" ]]; then
        echo "CANCEL"
        return 1
    fi
    
    # 返回清理后的命令
    echo "$command"
    return 0
}