# 读取单个字符（无需回车）
read_char() {
    local char
    #将内部字段分隔符设为空，不解释反斜杠转义，不显示输入内容，只读取 1 个字符，300秒超时，舍弃错误信息
    if ! IFS= read -rsn1 -t 300 char 2>/dev/null; then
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