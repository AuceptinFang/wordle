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
    
    # 确保读入最后一行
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

# 检查单词是否在词库中
# 每次循环创建多个进程，这里性能极其低下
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