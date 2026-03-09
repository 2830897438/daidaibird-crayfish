#!/bin/bash
# 呆呆鸟小龙虾配置脚本 - 自用 newapi 站点 API 配置
# 支持自定义 URL、API Key 和模型

CONFIG_DIR="$HOME/.daidaibird"
CONFIG_FILE="$CONFIG_DIR/config.env"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# 默认值
DEFAULT_URL="https://api.daidaibird.top"
DEFAULT_MODEL="gpt-4o"

print_banner() {
    echo -e "${CYAN}"
    echo "╔══════════════════════════════════════════════╗"
    echo "║       呆呆鸟小龙虾配置脚本 v1.0              ║"
    echo "║       自用 newapi 站点 API 配置              ║"
    echo "╚══════════════════════════════════════════════╝"
    echo -e "${NC}"
}

print_menu() {
    echo -e "${GREEN}[1]${NC} 配置 API (URL / Key / 模型)"
    echo -e "${GREEN}[2]${NC} 查看当前配置"
    echo -e "${GREEN}[3]${NC} 测试 API 连接"
    echo -e "${GREEN}[4]${NC} 导出环境变量"
    echo -e "${GREEN}[5]${NC} 切换模型"
    echo -e "${GREEN}[6]${NC} 删除配置"
    echo -e "${GREEN}[0]${NC} 退出"
    echo ""
}

load_config() {
    if [[ -f "$CONFIG_FILE" ]]; then
        source "$CONFIG_FILE"
    fi
}

save_config() {
    mkdir -p "$CONFIG_DIR"
    cat > "$CONFIG_FILE" <<EOF
# 呆呆鸟小龙虾配置文件 - 自动生成
# 生成时间: $(date '+%Y-%m-%d %H:%M:%S')

OPENCLAW_API_URL="${OPENCLAW_API_URL}"
OPENCLAW_API_KEY="${OPENCLAW_API_KEY}"
OPENCLAW_MODEL="${OPENCLAW_MODEL}"
EOF
    chmod 600 "$CONFIG_FILE"
    echo -e "${GREEN}配置已保存到 ${CONFIG_FILE}${NC}"
}

select_model() {
    echo -e "\n${CYAN}=== 选择模型 ===${NC}\n"
    echo -e "当前模型: ${YELLOW}${OPENCLAW_MODEL:-未设置}${NC}\n"

    local api_url="${OPENCLAW_API_URL:-$DEFAULT_URL}"
    local api_key="${OPENCLAW_API_KEY}"

    if [[ -n "$api_key" ]]; then
        echo "正在从 ${api_url} 获取可用模型列表..."
        local models_response
        models_response=$(curl -s \
            "${api_url}/v1/models" \
            -H "Authorization: Bearer ${api_key}" \
            --connect-timeout 5 \
            --max-time 10 2>&1)

        local model_ids
        model_ids=$(echo "$models_response" | grep -o '"id":"[^"]*"' | sed 's/"id":"//;s/"$//' | sort)

        if [[ -n "$model_ids" ]]; then
            local total
            total=$(echo "$model_ids" | wc -l)
            echo -e "${GREEN}找到 ${total} 个可用模型:${NC}\n"

            local i=1
            declare -a model_array=()
            while IFS= read -r model; do
                # 高亮当前使用的模型
                if [[ "$model" == "$OPENCLAW_MODEL" ]]; then
                    echo -e "  ${GREEN}${i}) ${model} ← 当前${NC}"
                else
                    echo "  ${i}) ${model}"
                fi
                model_array+=("$model")
                ((i++))
            done <<< "$model_ids"

            echo ""
            echo "  0) 手动输入自定义模型"
            echo ""
            read -r -p "选择模型编号 (回车保持不变): " model_num

            if [[ -z "$model_num" ]]; then
                OPENCLAW_MODEL="${OPENCLAW_MODEL:-$DEFAULT_MODEL}"
            elif [[ "$model_num" == "0" ]]; then
                read -r -p "输入自定义模型名称: " custom
                if [[ -n "$custom" ]]; then
                    OPENCLAW_MODEL="$custom"
                fi
            elif [[ "$model_num" =~ ^[0-9]+$ ]] && (( model_num >= 1 && model_num <= ${#model_array[@]} )); then
                OPENCLAW_MODEL="${model_array[$((model_num-1))]}"
                echo -e "已选择: ${GREEN}${OPENCLAW_MODEL}${NC}"
            else
                echo -e "${RED}无效选择，保持当前模型${NC}"
            fi
        else
            echo -e "${YELLOW}无法获取模型列表，请手动输入${NC}"
            read -r -p "模型名称 [${OPENCLAW_MODEL:-$DEFAULT_MODEL}]: " custom
            OPENCLAW_MODEL="${custom:-${OPENCLAW_MODEL:-$DEFAULT_MODEL}}"
        fi
    else
        echo -e "${YELLOW}尚未设置 API Key，请手动输入模型名称${NC}"
        read -r -p "模型名称 [${OPENCLAW_MODEL:-$DEFAULT_MODEL}]: " custom
        OPENCLAW_MODEL="${custom:-${OPENCLAW_MODEL:-$DEFAULT_MODEL}}"
    fi
}

configure_api() {
    echo -e "\n${CYAN}=== API 配置 ===${NC}\n"

    # URL
    read -r -p "API 地址 [${OPENCLAW_API_URL:-$DEFAULT_URL}]: " input_url
    OPENCLAW_API_URL="${input_url:-${OPENCLAW_API_URL:-$DEFAULT_URL}}"
    # 去除末尾斜杠
    OPENCLAW_API_URL="${OPENCLAW_API_URL%/}"

    # API Key
    if [[ -n "$OPENCLAW_API_KEY" ]]; then
        masked="${OPENCLAW_API_KEY:0:8}...${OPENCLAW_API_KEY: -4}"
        echo -e "当前 API Key: ${YELLOW}${masked}${NC}"
        read -r -p "输入新 API Key (留空保持不变): " input_key
        if [[ -n "$input_key" ]]; then
            OPENCLAW_API_KEY="$input_key"
        fi
    else
        read -r -p "API Key (sk-xxx): " input_key
        if [[ -z "$input_key" ]]; then
            echo -e "${RED}API Key 不能为空${NC}"
            return 1
        fi
        OPENCLAW_API_KEY="$input_key"
    fi

    # 模型 - 从 API 拉取可用列表
    select_model

    save_config
    echo -e "\n${GREEN}配置完成!${NC}"
    show_config
}

show_config() {
    echo -e "\n${CYAN}=== 当前配置 ===${NC}\n"
    if [[ ! -f "$CONFIG_FILE" ]]; then
        echo -e "${YELLOW}尚未配置，请先运行配置${NC}"
        return
    fi
    load_config
    echo -e "  API 地址: ${GREEN}${OPENCLAW_API_URL:-未设置}${NC}"
    if [[ -n "$OPENCLAW_API_KEY" ]]; then
        masked="${OPENCLAW_API_KEY:0:8}...${OPENCLAW_API_KEY: -4}"
        echo -e "  API Key:  ${GREEN}${masked}${NC}"
    else
        echo -e "  API Key:  ${RED}未设置${NC}"
    fi
    echo -e "  模型:     ${GREEN}${OPENCLAW_MODEL:-未设置}${NC}"
    echo ""
}

test_connection() {
    echo -e "\n${CYAN}=== 测试 API 连接 ===${NC}\n"
    load_config

    if [[ -z "$OPENCLAW_API_KEY" ]]; then
        echo -e "${RED}请先配置 API Key${NC}"
        return 1
    fi

    echo -e "正在测试连接 ${YELLOW}${OPENCLAW_API_URL}${NC} ..."
    echo -e "使用模型: ${YELLOW}${OPENCLAW_MODEL}${NC}\n"

    response=$(curl -s -w "\n%{http_code}" \
        "${OPENCLAW_API_URL}/v1/chat/completions" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer ${OPENCLAW_API_KEY}" \
        -d "{
            \"model\": \"${OPENCLAW_MODEL}\",
            \"messages\": [{\"role\": \"user\", \"content\": \"Hi, reply with only: OK\"}],
            \"max_tokens\": 10
        }" \
        --connect-timeout 10 \
        --max-time 30 2>&1)

    http_code=$(echo "$response" | tail -1)
    body=$(echo "$response" | sed '$d')

    if [[ "$http_code" == "200" ]]; then
        echo -e "${GREEN}连接成功! (HTTP $http_code)${NC}"
        # 提取回复内容
        reply=$(echo "$body" | grep -o '"content":"[^"]*"' | head -1 | sed 's/"content":"//;s/"$//')
        if [[ -n "$reply" ]]; then
            echo -e "模型回复: ${CYAN}${reply}${NC}"
        fi
    else
        echo -e "${RED}连接失败! (HTTP $http_code)${NC}"
        echo -e "响应: $body"
    fi
    echo ""
}

export_env() {
    echo -e "\n${CYAN}=== 导出环境变量 ===${NC}\n"
    load_config

    if [[ -z "$OPENCLAW_API_KEY" ]]; then
        echo -e "${RED}请先配置 API${NC}"
        return 1
    fi

    echo -e "将以下内容添加到你的 ${YELLOW}~/.bashrc${NC} 或 ${YELLOW}~/.zshrc${NC}:\n"
    echo -e "${GREEN}# 呆呆鸟小龙虾 API 配置${NC}"
    echo "export OPENAI_API_BASE=\"${OPENCLAW_API_URL}/v1\""
    echo "export OPENAI_API_KEY=\"${OPENCLAW_API_KEY}\""
    echo "export OPENAI_MODEL=\"${OPENCLAW_MODEL}\""
    echo ""
    echo "# 兼容变量"
    echo "export OPENAI_BASE_URL=\"${OPENCLAW_API_URL}/v1\""
    echo "export API_BASE_URL=\"${OPENCLAW_API_URL}\""
    echo ""

    read -r -p "是否自动写入 shell 配置文件? (y/N): " auto_write
    if [[ "$auto_write" =~ ^[Yy]$ ]]; then
        shell_rc="$HOME/.bashrc"
        [[ -n "$ZSH_VERSION" || "$SHELL" == */zsh ]] && shell_rc="$HOME/.zshrc"

        # 移除旧配置
        if grep -q "# 呆呆鸟小龙虾 API 配置" "$shell_rc" 2>/dev/null; then
            sed -i '/# 呆呆鸟小龙虾 API 配置/,/^$/d' "$shell_rc"
        fi

        cat >> "$shell_rc" <<EOF

# 呆呆鸟小龙虾 API 配置
export OPENAI_API_BASE="${OPENCLAW_API_URL}/v1"
export OPENAI_API_KEY="${OPENCLAW_API_KEY}"
export OPENAI_MODEL="${OPENCLAW_MODEL}"
export OPENAI_BASE_URL="${OPENCLAW_API_URL}/v1"
export API_BASE_URL="${OPENCLAW_API_URL}"

EOF
        echo -e "${GREEN}已写入 ${shell_rc}${NC}"
        echo -e "运行 ${YELLOW}source ${shell_rc}${NC} 使配置生效"
    fi
    echo ""
}

switch_model() {
    load_config
    select_model
    save_config
    echo ""
}

delete_config() {
    echo -e "\n${CYAN}=== 删除配置 ===${NC}\n"
    read -r -p "确认删除所有配置? (y/N): " confirm
    if [[ "$confirm" =~ ^[Yy]$ ]]; then
        rm -rf "$CONFIG_DIR"
        unset OPENCLAW_API_URL OPENCLAW_API_KEY OPENCLAW_MODEL
        echo -e "${GREEN}配置已删除${NC}"
    else
        echo "已取消"
    fi
    echo ""
}

# === 主流程 ===

# 支持命令行参数快捷操作
case "${1:-}" in
    --url)
        load_config
        OPENCLAW_API_URL="${2:-$DEFAULT_URL}"
        OPENCLAW_API_URL="${OPENCLAW_API_URL%/}"
        save_config
        exit 0
        ;;
    --key)
        load_config
        OPENCLAW_API_KEY="${2:?请提供 API Key}"
        save_config
        exit 0
        ;;
    --model)
        load_config
        OPENCLAW_MODEL="${2:?请提供模型名称}"
        save_config
        exit 0
        ;;
    --test)
        load_config
        test_connection
        exit $?
        ;;
    --show)
        load_config
        show_config
        exit 0
        ;;
    --export)
        load_config
        export_env
        exit 0
        ;;
    --help|-h)
        echo "用法: $0 [选项]"
        echo ""
        echo "交互模式:  $0"
        echo ""
        echo "快捷参数:"
        echo "  --url <URL>      设置 API 地址"
        echo "  --key <KEY>      设置 API Key"
        echo "  --model <MODEL>  设置模型"
        echo "  --test           测试连接"
        echo "  --show           查看配置"
        echo "  --export         导出环境变量"
        echo "  -h, --help       显示帮助"
        exit 0
        ;;
esac

# 交互模式
print_banner
load_config

while true; do
    print_menu
    read -r -p "请选择 [0-6]: " choice
    case "$choice" in
        1) configure_api ;;
        2) show_config ;;
        3) test_connection ;;
        4) export_env ;;
        5) switch_model ;;
        6) delete_config ;;
        0) echo -e "${GREEN}再见!${NC}"; exit 0 ;;
        *) echo -e "${RED}无效选择${NC}\n" ;;
    esac
done
