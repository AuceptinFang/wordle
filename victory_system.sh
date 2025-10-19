#!/bin/bash

# ==================== 胜利动画系统 ====================

# 显示胜利动画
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
                # 其他文字用白色
                echo -e "${WHITE}$line${NC}"
            fi
            # 添加动画效果 - 逐行显示
            sleep 0.1
        done < "$animation_file"
        
        echo
        echo -e "${PURPLE}${BOLD}    按任意键继续... ${NC}"
        read_char > /dev/null
    else
        # 如果动画文件不存在，显示简单的胜利信息
        echo
        echo -e "${GREEN}${BOLD}    🎉🎉🎉 Congratulations! 🎉🎉🎉${NC}"
        echo
        echo -e "${GRAY}按任意键继续...${NC}"
        read_char > /dev/null
    fi
}