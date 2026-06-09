# genpwd

[中文文档](README.zh-CN.md)

A lightweight Bash CLI password generator. Uses `/dev/urandom` as the entropy source, zero dependencies, ready to use.

## Features

- 4 preset password strategies (strong / standard / simple / pin)
- Custom password length and count
- Exclude confusable characters (0/O/o, 1/I/l/L, etc.)
- Password strength evaluation (weak / medium / strong / very strong)
- Copy to clipboard (requires xclip)

## Install

```bash
git clone https://github.com/zongwu233/genpswd.git
cd genpswd
chmod +x genpwd.sh

# Optional: add to PATH for global access
sudo ln -s "$(pwd)/genpwd.sh" /usr/local/bin/genpwd
```

## Usage

### Basic

```bash
# Generate a 12-char standard password (upper + lower + digits + symbols)
./genpwd.sh
```

### Strategy

```bash
# Strong password (16 chars)
./genpwd.sh -s strong

# Simple password (8 chars, no symbols)
./genpwd.sh -s simple

# Numeric PIN (6 digits)
./genpwd.sh -s pin
```

### Options

```bash
# Custom length
./genpwd.sh -l 20

# Generate 5 passwords at once
./genpwd.sh -c 5

# Exclude confusable characters
./genpwd.sh -e

# Hide strength evaluation
./genpwd.sh -S

# Copy to clipboard
./genpwd.sh -x

# Combine: strong password + clipboard (strength shown by default)
./genpwd.sh -s strong -x
```

## All Options

```
Usage: genpwd.sh [options]

Options:
  -s, --strategy    Strategy: strong|standard|simple|pin (default: standard)
  -l, --length      Custom password length (overrides strategy default)
  -c, --count       Number of passwords to generate (default: 1)
  -e, --exclude     Exclude confusable characters (0/O/o, 1/I/l/L)
  -S, --no-strength Hide password strength evaluation
  -x, --clipboard   Copy to clipboard (requires xclip)
  -h, --help        Show help
```

## Strategies

| Strategy | Length | Charset | Use Case |
|----------|--------|---------|----------|
| strong | 16 | upper + lower + digits + symbols | Critical accounts |
| standard | 12 | upper + lower + digits + symbols | General registration |
| simple | 8 | upper + lower + digits | Low-security needs |
| pin | 6 | digits only | PIN codes |

## Dependencies

- **Bash 4.0+**
- **xclip** (optional, for `-x` clipboard support)

```bash
# Ubuntu / Debian
sudo apt install xclip

# macOS (pbcopy built-in, no install needed)
```
