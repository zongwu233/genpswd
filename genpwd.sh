#!/usr/bin/env bash
set -euo pipefail

# ── 字符集定义 ──────────────────────────────────────────────
readonly UPPER="ABCDEFGHIJKLMNOPQRSTUVWXYZ"
readonly LOWER="abcdefghijklmnopqrstuvwxyz"
readonly DIGITS="0123456789"
readonly SYMBOLS='!@#$%^&*()-_=+[]{}|;:,.<>?'

readonly CONFUSING="Oo0Il1L"

# ── 策略默认值 ──────────────────────────────────────────────
declare -A STRATEGY_LENGTH=(
    [strong]=16
    [standard]=12
    [simple]=8
    [pin]=6
)

# ── 默认参数 ────────────────────────────────────────────────
strategy="standard"
custom_length=""
count=1
exclude_confusing=false
show_strength=true
use_clipboard=false

# ── 帮助信息 ────────────────────────────────────────────────
usage() {
    cat <<'EOF'
用法: genpwd.sh [选项]

选项:
  -s, --strategy    策略: strong|standard|simple|pin (默认: standard)
  -l, --length      自定义密码长度 (覆盖策略默认长度)
  -c, --count       生成密码数量 (默认: 1)
  -e, --exclude     排除易混淆字符 (0/O/o, 1/I/l/L)
  -S, --no-strength 隐藏密码强度评估
  -x, --clipboard   复制到剪贴板 (需要 xclip)
  -h, --help        显示帮助
EOF
    exit 0
}

# ── 参数解析 ────────────────────────────────────────────────
require_arg() {
    if [[ -z "${2:-}" ]]; then
        echo "错误: $1 需要一个参数" >&2
        exit 1
    fi
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -s|--strategy)
                require_arg "$1" "${2:-}"
                strategy="$2"
                shift 2
                ;;
            -l|--length)
                require_arg "$1" "${2:-}"
                custom_length="$2"
                shift 2
                ;;
            -c|--count)
                require_arg "$1" "${2:-}"
                count="$2"
                shift 2
                ;;
            -e|--exclude)
                exclude_confusing=true
                shift
                ;;
            -S|--no-strength)
                show_strength=false
                shift
                ;;
            -x|--clipboard)
                use_clipboard=true
                shift
                ;;
            -h|--help)
                usage
                ;;
            *)
                echo "错误: 未知选项 '$1'" >&2
                exit 1
                ;;
        esac
    done
}

# ── 从字符串中移除指定字符 ──────────────────────────────────
remove_chars() {
    local input="$1"
    local remove="$2"
    local result=""
    local i char

    for ((i = 0; i < ${#input}; i++)); do
        char="${input:i:1}"
        if [[ "$remove" != *"$char"* ]]; then
            result+="$char"
        fi
    done
    echo "$result"
}

# ── 构建字符集 ──────────────────────────────────────────────
build_charset() {
    local charset=""

    case "$strategy" in
        strong|standard)
            charset="${UPPER}${LOWER}${DIGITS}${SYMBOLS}"
            ;;
        simple)
            charset="${UPPER}${LOWER}${DIGITS}"
            ;;
        pin)
            charset="${DIGITS}"
            ;;
        *)
            echo "未知策略: $strategy" >&2
            exit 1
            ;;
    esac

    if $exclude_confusing; then
        charset=$(remove_chars "$charset" "$CONFUSING")
    fi

    echo "$charset"
}

# ── 从字符集中随机取一个字符 ────────────────────────────────
random_char() {
    local charset="$1"
    local len=${#charset}
    local byte
    byte=$(od -An -N1 -tu1 /dev/urandom | tr -d ' ')
    echo "${charset:byte % len:1}"
}

# ── 生成单个密码 ────────────────────────────────────────────
generate_password() {
    local charset="$1"
    local length="$2"
    local password=""
    local i

    for ((i = 0; i < length; i++)); do
        password+=$(random_char "$charset")
    done

    # 确保每类字符至少出现一次（pin 策略除外）
    if [[ "$strategy" != "pin" ]]; then
        password=$(ensure_diversity "$password" "$charset" "$length")
    fi

    echo "$password"
}

# ── 确保字符多样性 ──────────────────────────────────────────
ensure_diversity() {
    local password="$1"
    local charset="$2"
    local length="$3"

    local upper="${UPPER}"
    local lower="${LOWER}"
    local digits="${DIGITS}"
    local symbols="${SYMBOLS}"

    if $exclude_confusing; then
        upper=$(remove_chars "$upper" "$CONFUSING")
        lower=$(remove_chars "$lower" "$CONFUSING")
        digits=$(remove_chars "$digits" "$CONFUSING")
    fi

    # 构建必选字符列表（至少各一个）
    local required=""

    if [[ "$strategy" != "pin" && "$strategy" != "simple" ]]; then
        # 需要特殊字符的策略
        local sym="${symbols}"
        $exclude_confusing && sym=$(remove_chars "$sym" "$CONFUSING")
        required+=$(random_char "$sym")
    fi

    if [[ "$strategy" != "pin" ]]; then
        required+=$(random_char "$upper")
        required+=$(random_char "$lower")
        required+=$(random_char "$digits")
    fi

    # 如果密码已经满足多样性，直接返回
    local has_upper has_lower has_digit has_symbol
    has_upper=false; has_lower=false; has_digit=false; has_symbol=false

    local i char
    for ((i = 0; i < ${#password}; i++)); do
        char="${password:i:1}"
        [[ "$upper" == *"$char"* ]] && has_upper=true
        [[ "$lower" == *"$char"* ]] && has_lower=true
        [[ "$digits" == *"$char"* ]] && has_digit=true
        if [[ "$strategy" != "pin" && "$strategy" != "simple" ]]; then
            [[ "$symbols" == *"$char"* ]] && has_symbol=true
        fi
    done

    if [[ "$strategy" == "simple" ]]; then
        $has_upper && $has_lower && $has_digit && echo "$password" && return
    elif [[ "$strategy" != "pin" ]]; then
        $has_upper && $has_lower && $has_digit && $has_symbol && echo "$password" && return
    fi

    # ensure_diversity: 替换随机位置确保每类字符至少出现一次
    local arr=()
    for ((i = 0; i < ${#password}; i++)); do
        arr+=("${password:i:1}")
    done

    local ri=0
    if ! $has_upper && [[ -n "$upper" ]]; then
        arr[$((ri % length))]=$(random_char "$upper")
        ((ri++))
    fi
    if ! $has_lower && [[ -n "$lower" ]]; then
        arr[$((ri % length))]=$(random_char "$lower")
        ((ri++))
    fi
    if ! $has_digit && [[ -n "$digits" ]]; then
        arr[$((ri % length))]=$(random_char "$digits")
        ((ri++))
    fi
    if [[ "$strategy" != "pin" && "$strategy" != "simple" ]] && ! $has_symbol; then
        arr[$((ri % length))]=$(random_char "$symbols")
        ((ri++))
    fi

    local result=""
    for char in "${arr[@]}"; do
        result+="$char"
    done
    echo "$result"
}

# ── 密码强度评估 ────────────────────────────────────────────
evaluate_strength() {
    local password="$1"
    local len=${#password}
    local score=0

    # 长度得分
    if   ((len >= 16)); then ((score += 4))
    elif ((len >= 12)); then ((score += 3))
    elif ((len >= 8));  then ((score += 2))
    else ((score += 1))
    fi

    # 字符多样性得分
    [[ "$password" =~ [A-Z] ]] && ((score++))
    [[ "$password" =~ [a-z] ]] && ((score++))
    [[ "$password" =~ [0-9] ]] && ((score++))
    [[ "$password" =~ [^A-Za-z0-9] ]] && ((score++))

    # 熵估算（字符池大小的 log2）
    local pool=0
    [[ "$password" =~ [A-Z] ]] && ((pool += 26))
    [[ "$password" =~ [a-z] ]] && ((pool += 26))
    [[ "$password" =~ [0-9] ]] && ((pool += 10))
    [[ "$password" =~ [^A-Za-z0-9] ]] && ((pool += 30))

    if ((pool > 0)); then
        local entropy
        entropy=$(echo "scale=0; $len * l($pool) / l(2)" | bc -l 2>/dev/null | cut -d. -f1)
        if ((entropy >= 80));  then ((score += 2))
        elif ((entropy >= 60)); then ((score += 1))
        fi
    fi

    # 输出等级
    if   ((score >= 9)); then echo "very strong"
    elif ((score >= 7)); then echo "strong"
    elif ((score >= 5)); then echo "medium"
    else echo "weak"
    fi
}

# ── 复制到剪贴板 ────────────────────────────────────────────
copy_to_clipboard() {
    local text="$1"

    if command -v xclip &>/dev/null; then
        echo -n "$text" | xclip -selection clipboard
        return 0
    elif command -v pbcopy &>/dev/null; then
        echo -n "$text" | pbcopy
        return 0
    else
        echo "提示: 未找到 xclip 或 pbcopy，无法复制到剪贴板" >&2
        return 1
    fi
}

# ── 主流程 ──────────────────────────────────────────────────
main() {
    parse_args "$@"

    if [[ -z "${STRATEGY_LENGTH[$strategy]+x}" ]]; then
        echo "错误: 未知策略 '$strategy'，可选: strong, standard, simple, pin" >&2
        exit 1
    fi

    local length="${custom_length:-${STRATEGY_LENGTH[$strategy]}}"

    if ! [[ "$length" =~ ^[0-9]+$ ]] || ((length < 1)); then
        echo "错误: 密码长度必须为正整数" >&2
        exit 1
    fi

    local charset
    charset=$(build_charset)

    if [[ -z "$charset" ]]; then
        echo "错误: 字符集为空（排除字符后无可用字符）" >&2
        exit 1
    fi

    local i password
    for ((i = 0; i < count; i++)); do
        password=$(generate_password "$charset" "$length")
        echo "$password"

        if $show_strength; then
            local strength
            strength=$(evaluate_strength "$password")
            echo "  strength: $strength"
        fi
    done

    if $use_clipboard; then
        copy_to_clipboard "$password"
    fi
}

main "$@"
