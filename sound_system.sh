#!/bin/bash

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