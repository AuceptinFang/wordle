## 基础实现功能 √
- 绿色:字母位置正确
- 黄色:字母正确位置错误
- 灰色:字母错误

## 附加功能:
- 难度关卡分级(5个字母，6个字母...) √
- 分数排行榜(规则可以自己定)    （什么积分规则？）
- 附加提示选择(用户可选择一个字母提示) （不知道怎么交互）
- 动画音效设计 （未测试）



## shell基本语法

### 输出 echo
基本语法：echo [选项] [字符串]

`echo "hello world"`
>hello world  

选项中填入 `-e` 启用转移字符的识别
`echo -e "hello\nworld"`
>hello
>world

颜色样式用`\033[?m`设置，比如`echo -e "\033[0;31mhello world"`输出的文本就是红的，把31改为32就变成了绿色，背景同理。`\033[0m`为重置样式，分号分隔属性。重置应当在每次echo后增加以避免样式干扰

`${name}`解析一个变量，这样就可以`RED='\033[31m'`再`echo -e "${RED}hello world`以增加代码可读性

### 控制语句
#### if
```bash
if [ condition ]; then
    commands
elif [ condition2 ] then
    commands
else
    commands
fi
```
注意分号，以及不用大括号表示边界，而是then 和 fi（这点和lua很像）
#### case
```bash
case $var in
    p1)
        commands
        ;;
    p2)
        commmands
        ;;
    *)
        commands
        ;;
esac
```
变量前用$标记，每个case的右括号，结尾的;;还有通配符*表示default，结束的esac

#### for
可以有c风格的，但是套两层括号，结束还有分号；也可以列表循环，for * in *格式
```bash
for ((row=0; row<MAX_TRIES; row++)); do
done

for i in "${WORD_LIST[@]}"; do
    local dict_word=$(echo "$i" | tr '[:lower:]' '[:upper:]' | tr -d '\r\n ')
    if [[ "$word" == "$dict_word" ]]; then
        return 0
    fi
done
```

#### while
```bash
while [condition]; do
done
```

### 函数
声明时，参数写在函数体里面
```bash
validate_and_color_word() {
    local guess=$1
    local target=$2
    
    ……
    return 1
}
```
调用时直接传入
```bash
validate_and_color_word "$current_word" "$target_word"
#如果有数字，直接跟在后面即可
sum 10 20
```

### 数组
#### 声明数组
```bash
declare -a game_board
declare -a board_colors
```

#### 数组赋值和访问
```bash
# 赋值
game_board[$((i*WORD_LENGTH + j))]=" "
board_colors[$idx]="empty"

# 访问
char="${game_board[$idx]}"
color="${board_colors[$idx]}"

# 获取数组长度，@表示数组的所有元素，#获取长度
TOTAL_WORDS=${#WORD_LIST[@]}
```


#### 读取文件到数组
```bash
mapfile -t WORD_LIST < "$WORDS_FILE"
```

### 关联数组（键值对）
```bash
# 声明关联数组
declare -A target_chars

# 赋值和访问
target_chars=(["input"]="a")
echo "${target_char["input"]}"
```

### 字符串操作
#### 字符串长度
```bash
if [[ ${#current_word} -eq $WORD_LENGTH ]]; then
```

#### 字符串截取
```bash
# 截取单个字符
guess_char="${guess:$i:1}"
target_char="${target:$i:1}"
```

#### 字符串转换
```bash
# 转大写
guess=$(echo "$guess" | tr '[:lower:]' '[:upper:]')
# 删除特定字符
target_word=$(echo "$target_word" | tr -d '\r\n')
```

### 终端控制
#### 光标和屏幕控制
```bash
# 清屏并移动光标到顶部
printf '\033[2J\033[H'

# 隐藏/显示光标
printf '\033[?25l'  # 隐藏
printf '\033[?25h'  # 显示
```

#### 终端设置
```bash
# 禁用回显
stty -echo

# 恢复回显
stty echo
```

### 输入处理
#### 读取单个字符

可以重定位到输入位置，如/dev/null就是会被立即丢弃的Linux空设备
```bash
# 读取单个字符，不需要回车
read -rsn1 char

# 带超时读取
read -rsn2 -t 0.1 char2 2>/dev/null
```

### 其他
加载文件
`source "$SCRIPT_DIR/config.sh"`类似于lua的dofile，在当前进程执行一个脚本，保留函数和变量


信号处理
```bash
# 设置退出时的清理操作
trap 'show_cursor; stty echo; exit' INT TERM EXIT
```

随机数生成
```bash
# 生成随机数
target_word="${WORD_LIST[$((RANDOM % TOTAL_WORDS))]}"
```

时间
```bash
# 获取当前日期
flag="WORDLE_GUI_MASTER_$(date +%Y%m%d)_${wins}WINS"
```

tr 
一个用于字符替换、删除或压缩的 Linux 命令。
`tr '[:lower:]' '[:upper:]'`将小写字母的字符集转成大写的