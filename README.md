# genpwd

一个轻量的 Bash CLI 密码生成器。使用 `/dev/urandom` 作为随机源，零外部依赖，开箱即用。

## 功能

- 4 种预设密码策略（strong / standard / simple / pin）
- 自定义密码长度和生成数量
- 排除易混淆字符（0/O/o, 1/I/l/L 等）
- 密码强度评估（弱/中/强/极强）
- 一键复制到剪贴板（需要 xclip）

## 安装

```bash
# 克隆到本地
git clone <repo-url> ~/project/genpwd

# 添加执行权限
chmod +x ~/project/genpwd/genpwd.sh

# （可选）创建全局软链接，任意目录可用
sudo ln -s ~/project/genpwd/genpwd.sh /usr/local/bin/genpwd
```

## 使用

### 基本用法

```bash
# 默认生成 12 位标准密码（大小写 + 数字 + 特殊字符）
./genpwd.sh
```

### 指定策略

```bash
# 强密码（16 位）
./genpwd.sh -s strong

# 简单密码（8 位，不含特殊字符）
./genpwd.sh -s simple

# 纯数字 PIN（6 位）
./genpwd.sh -s pin
```

### 自定义参数

```bash
# 自定义长度
./genpwd.sh -l 20

# 一次生成 5 个密码
./genpwd.sh -c 5

# 排除易混淆字符
./genpwd.sh -e
```

### 附加功能

```bash
# 显示密码强度评估
./genpwd.sh -S

# 复制到剪贴板
./genpwd.sh -x

# 组合使用：生成强密码 + 强度评估 + 复制到剪贴板
./genpwd.sh -s strong -S -x
```

## 全部选项

```
用法: genpwd.sh [选项]

选项:
  -s, --strategy   密码策略: strong|standard|simple|pin (默认: standard)
  -l, --length     自定义密码长度 (覆盖策略默认长度)
  -c, --count      生成密码数量 (默认: 1)
  -e, --exclude    排除易混淆字符 (0/O/o, 1/I/l/L)
  -S, --strength   显示密码强度评估
  -x, --clipboard  复制到剪贴板 (需要 xclip)
  -h, --help       显示帮助
```

## 密码策略

| 策略 | 长度 | 字符集 | 适用场景 |
|------|------|--------|----------|
| strong | 16 | 大小写 + 数字 + 特殊字符 | 重要账户（银行、主邮箱） |
| standard | 12 | 大小写 + 数字 + 特殊字符 | 常规网站注册 |
| simple | 8 | 大小写 + 数字 | 简单场景 |
| pin | 6 | 纯数字 | PIN 码 |

## 依赖

- **Bash 4.0+**
- **xclip**（可选，仅 `-x` 剪贴板功能需要）

```bash
# Ubuntu / Debian
sudo apt install xclip

# macOS（自带 pbcopy，无需额外安装）
```
