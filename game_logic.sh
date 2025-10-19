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