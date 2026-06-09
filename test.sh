#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
GENPWD="$SCRIPT_DIR/genpwd.sh"

pass=0
fail=0

assert() {
    local desc="$1"
    local result="$2"
    if $result; then
        ((pass++))
    else
        ((fail++))
        echo "FAIL: $desc"
    fi
}

# ── 默认生成：12 位密码 + 强度行 ────────────────────────────
test_default() {
    local output
    output=$("$GENPWD")
    local password
    password=$(echo "$output" | head -1)
    [[ ${#password} -eq 12 ]] && [[ "$password" =~ [^A-Za-z0-9] ]]
}
assert "默认生成 12 位含特殊字符" test_default

# ── 默认显示强度评估 ────────────────────────────────────────
test_default_strength() {
    local output
    output=$("$GENPWD")
    [[ "$output" == *"strength:"* ]]
}
assert "默认显示强度评估" test_default_strength

# ── -S 隐藏强度评估 ─────────────────────────────────────────
test_no_strength() {
    local output
    output=$("$GENPWD" -S)
    [[ "$output" != *"strength:"* ]]
}
assert "-S 隐藏强度评估" test_no_strength

# ── strong 策略：16 位 ─────────────────────────────────────
test_strong_length() {
    local output
    output=$("$GENPWD" -s strong)
    local password
    password=$(echo "$output" | head -1)
    [[ ${#password} -eq 16 ]]
}
assert "strong 策略生成 16 位" test_strong_length

# ── simple 策略：8 位，无特殊字符 ──────────────────────────
test_simple() {
    local output
    output=$("$GENPWD" -s simple)
    local password
    password=$(echo "$output" | head -1)
    [[ ${#password} -eq 8 ]] && [[ "$password" =~ ^[A-Za-z0-9]+$ ]]
}
assert "simple 策略 8 位无特殊字符" test_simple

# ── pin 策略：6 位纯数字 ───────────────────────────────────
test_pin() {
    local output
    output=$("$GENPWD" -s pin)
    local password
    password=$(echo "$output" | head -1)
    [[ ${#password} -eq 6 ]] && [[ "$password" =~ ^[0-9]+$ ]]
}
assert "pin 策略 6 位纯数字" test_pin

# ── 自定义长度 ──────────────────────────────────────────────
test_custom_length() {
    local output
    output=$("$GENPWD" -l 20)
    local password
    password=$(echo "$output" | head -1)
    [[ ${#password} -eq 20 ]]
}
assert "自定义长度 20 位" test_custom_length

# ── 生成多个密码 ────────────────────────────────────────────
test_count() {
    local output
    output=$("$GENPWD" -c 5)
    local passwords
    passwords=$(echo "$output" | grep -v "strength:")
    local lines
    lines=$(echo "$passwords" | wc -l)
    [[ $lines -eq 5 ]]
}
assert "生成 5 个密码" test_count

# ── 排除易混淆字符 ──────────────────────────────────────────
test_exclude() {
    local output password
    output=$("$GENPWD" -e -c 10)
    password=$(echo "$output" | grep -v "strength:")
    [[ "$password" != *[Oo0Il1L]* ]]
}
assert "排除易混淆字符后不含 Oo0Il1L" test_exclude

# ── 缺少参数报错 ────────────────────────────────────────────
test_missing_arg() {
    local output
    output=$("$GENPWD" -s 2>&1) || true
    [[ "$output" == *"需要一个参数"* ]]
}
assert "-s 缺值时报错提示" test_missing_arg

# ── 错误策略退出码 ──────────────────────────────────────────
test_invalid_strategy() {
    "$GENPWD" -s unknown &>/dev/null
    [[ $? -ne 0 ]]
}
assert "无效策略返回非零退出码" test_invalid_strategy

# ── 未知选项报错 ────────────────────────────────────────────
test_unknown_option() {
    local output
    output=$("$GENPWD" --bogus 2>&1)
    [[ $? -ne 0 ]] && [[ "$output" == *"未知选项"* ]]
}
assert "未知选项报错提示" test_unknown_option

# ── 帮助输出 ────────────────────────────────────────────────
test_help() {
    local output
    output=$("$GENPWD" -h)
    [[ "$output" == *"用法:"* ]] && [[ "$output" == *"--strategy"* ]]
}
assert "帮助输出包含用法和选项" test_help

# ── 字符多样性：大小写 + 数字 + 特殊字符各至少一个 ────────
test_diversity() {
    local output password i
    for ((i = 0; i < 20; i++)); do
        output=$("$GENPWD")
        password=$(echo "$output" | head -1)
        [[ "$password" =~ [A-Z] ]] && [[ "$password" =~ [a-z] ]] && \
        [[ "$password" =~ [0-9] ]] && [[ "$password" =~ [^A-Za-z0-9] ]] || return 1
    done
}
assert "standard 策略 20 次均包含四类字符" test_diversity

# ── 汇总 ────────────────────────────────────────────────────
echo ""
echo "结果: $pass 通过, $fail 失败"
[[ $fail -eq 0 ]]
