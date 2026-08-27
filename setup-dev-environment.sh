#!/usr/bin/env bash
# ========================================================
# Script: setup-dev-environment.sh
# Purpose: Setup development environment on macOS/Linux/WSL
# Created by: Muhammad Faizal Bin Ehsan
# Contact: https://github.com/mfaizalbe
# Date: 2026-02-16
# ========================================================

# ---------------------------
# Colors
# ---------------------------
RED="\033[0;31m"
GREEN="\033[0;32m"
YELLOW="\033[1;33m"
BLUE="\033[0;34m"
NC="\033[0m" # No Color

# ---------------------------
# Logging
# ---------------------------
LOG_FILE="setup-log-$(date +%Y%m%d-%H%M%S).txt"
exec > >(tee -a "$LOG_FILE") 2>&1

echo -e "${BLUE}=====================================${NC}"
echo -e "${BLUE} One-Click Dev Environment Setup${NC}"
echo -e "${BLUE}Log file: $LOG_FILE${NC}"
echo -e "${BLUE}=====================================${NC}"

# ---------------------------
# Progress Bar Function
# ---------------------------
progress_bar() {
    local duration=$1
    local msg=$2
    echo -ne "${YELLOW}$msg ${NC}"
    for ((i=0; i<20; i++)); do
        echo -ne "▮"
        sleep $(bc -l <<< "$duration/20")
    done
    echo -e " ${GREEN}Done!${NC}"
}

# ---------------------------
# Helper for installation with progress
# ---------------------------
install_tool() {
    TOOL_NAME=$1
    CMD_CHECK=$2
    INSTALL_CMD=$3
    ESTIMATED_TIME=$4

    echo -e "${BLUE}Installing $TOOL_NAME...${NC}"
    if ! command -v $CMD_CHECK &> /dev/null; then
        progress_bar $ESTIMATED_TIME "Installing $TOOL_NAME..."
        eval $INSTALL_CMD
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}$TOOL_NAME installed successfully!${NC}"
        else
            echo -e "${RED}Failed to install $TOOL_NAME.${NC}"
        fi
    else
        echo -e "${GREEN}$TOOL_NAME is already installed.${NC}"
    fi
}

# ---------------------------
# OS Detection
# ---------------------------
OS="$(uname -s)"
echo -e "${YELLOW}Detected OS: $OS${NC}"

# ---------------------------
# macOS / Linux / WSL Setup
# ---------------------------
if [[ "$OS" == "Darwin" ]]; then
    echo -e "${YELLOW}Running macOS setup...${NC}"

    # Install Homebrew if missing
    if ! command -v brew &> /dev/null; then
        echo -e "${YELLOW}Installing Homebrew...${NC}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

        # Load brew environment into the current shell (Apple Silicon vs Intel path)
        if [ -x /opt/homebrew/bin/brew ]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
        elif [ -x /usr/local/bin/brew ]; then
            eval "$(/usr/local/bin/brew shellenv)"
        fi
    fi

    echo -e "${YELLOW}Updating Homebrew...${NC}"
    brew update

    echo -e "${YELLOW}Installing tools from Brewfile...${NC}"
    brew bundle --file ./Brewfile --verbose

    # Install these casks individually with a pre-check: brew bundle errors on a
    # path conflict if the app was already installed manually outside Homebrew.
    if ! command -v docker &> /dev/null; then
        echo -e "${YELLOW}Installing Docker Desktop...${NC}"
        brew install --cask docker-desktop
    else
        echo -e "${GREEN}Docker is already installed, skipping Docker Desktop cask.${NC}"
    fi

    if ! command -v code &> /dev/null; then
        echo -e "${YELLOW}Installing Visual Studio Code...${NC}"
        brew install --cask visual-studio-code
    else
        echo -e "${GREEN}VS Code is already installed, skipping cask.${NC}"
    fi

elif [[ "$OS" == "Linux" ]]; then
    echo -e "${YELLOW}Running Linux / WSL setup...${NC}"

    # Install Homebrew if missing
    if ! command -v brew &> /dev/null; then
        echo -e "${YELLOW}Installing Homebrew (Linux)...${NC}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

        # Load brew environment into the current shell (multi-user vs single-user install path)
        if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
            eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
        elif [ -x "$HOME/.linuxbrew/bin/brew" ]; then
            eval "$("$HOME/.linuxbrew/bin/brew" shellenv)"
        fi
    fi

    echo -e "${YELLOW}Updating Homebrew...${NC}"
    brew update

    echo -e "${YELLOW}Installing tools from Brewfile (no cask)...${NC}"
    brew bundle --file ./Brewfile --no-cask --verbose
fi


# Setup NVM environment (works for both macOS and Linux if installed via Brewfile)
if command -v nvm &> /dev/null || [ -d "$(brew --prefix nvm 2>/dev/null)" ]; then
    export NVM_DIR="$HOME/.nvm"
    mkdir -p "$NVM_DIR"

    if [ -s "$(brew --prefix nvm)/nvm.sh" ]; then
        source "$(brew --prefix nvm)/nvm.sh"
    fi

    if ! command -v node &> /dev/null; then
        progress_bar 5 "Installing Node.js LTS..."
        nvm install --lts
    fi

    # Persist NVM loading into the user's shell rc so node/npm are on PATH in
    # new terminals too, not just for the lifetime of this script.
    case "$SHELL" in
        */zsh) SHELL_RC="$HOME/.zshrc" ;;
        */bash) SHELL_RC="$HOME/.bash_profile" ;;
        *) SHELL_RC="" ;;
    esac

    if [ -n "$SHELL_RC" ] && ! grep -q 'NVM_DIR' "$SHELL_RC" 2>/dev/null; then
        {
            echo ''
            echo '# NVM (added by quick-dev-env-setup)'
            echo 'export NVM_DIR="$HOME/.nvm"'
            echo '[ -s "$(brew --prefix nvm)/nvm.sh" ] && \. "$(brew --prefix nvm)/nvm.sh"'
        } >> "$SHELL_RC"
        echo -e "${GREEN}Added NVM loader to $SHELL_RC (restart your terminal or 'source $SHELL_RC').${NC}"
    fi
fi

# ---------------------------
# Git Identity & Credential Helper
# ---------------------------
echo -e "${YELLOW}Checking Git identity...${NC}"
if [ -z "$(git config --global user.name)" ]; then
    read -rp "Git user.name is not set. Enter your name: " GIT_NAME
    git config --global user.name "$GIT_NAME"
fi
if [ -z "$(git config --global user.email)" ]; then
    read -rp "Git user.email is not set. Enter your email: " GIT_EMAIL
    git config --global user.email "$GIT_EMAIL"
fi

if [ -z "$(git config --global credential.helper)" ]; then
    if [[ "$OS" == "Darwin" ]]; then
        git config --global credential.helper osxkeychain
    else
        git config --global credential.helper "cache --timeout=3600"
    fi
    echo -e "${GREEN}Git credential helper configured.${NC}"
fi

# ---------------------------
# GitHub CLI Authentication
# ---------------------------
if command -v gh &> /dev/null; then
    if ! gh auth status &> /dev/null; then
        read -rp "GitHub CLI is not authenticated. Run 'gh auth login' now? [Y/n] " GH_LOGIN
        if [[ ! "$GH_LOGIN" =~ ^[Nn]$ ]]; then
            gh auth login
        fi
    else
        echo -e "${GREEN}GitHub CLI is already authenticated.${NC}"
    fi
fi

# ---------------------------
# AWS Configuration
# ---------------------------
if command -v aws &> /dev/null; then
    if ! aws sts get-caller-identity &> /dev/null; then
        read -rp "AWS credentials are not configured. Run 'aws configure' now? [Y/n] " AWS_CONFIGURE
        if [[ ! "$AWS_CONFIGURE" =~ ^[Nn]$ ]]; then
            aws configure
        fi
    else
        echo -e "${GREEN}AWS credentials are already configured.${NC}"
    fi
fi

# ---------------------------
# Verification
# ---------------------------
echo -e "${YELLOW}Running Verification...${NC}"
commands=("git" "gh" "docker" "aws" "terraform" "node" "python3" "kubectl" "helm" "code")

for cmd in "${commands[@]}"; do
    echo -e "${BLUE}Checking $cmd...${NC}"
    if command -v $cmd &> /dev/null; then
        echo -e "${GREEN}$cmd is installed at: $(which $cmd)${NC}"
        # kubectl/helm dropped the --version flag in favor of a "version" subcommand
        case "$cmd" in
            kubectl) kubectl version --client ;;
            helm) helm version ;;
            *) $cmd --version ;;
        esac
    else
        echo -e "${RED}❌ $cmd is NOT installed.${NC}"
        
        # Special handling for Docker
        if [[ "$cmd" == "docker" ]]; then
            echo -e "${YELLOW}Opening Docker Desktop download page...${NC}"
            if [[ "$OS" == "Darwin" ]]; then
                open "https://www.docker.com/products/docker-desktop"
            else
                xdg-open "https://www.docker.com/products/docker-desktop" &>/dev/null
            fi
        fi

        # Special handling for VSCode
        if [[ "$cmd" == "code" ]]; then
            echo -e "${YELLOW}Opening Visual Studio Code download page...${NC}"
            if [[ "$OS" == "Darwin" ]]; then
                open "https://code.visualstudio.com"
            else
                xdg-open "https://code.visualstudio.com" &>/dev/null
            fi
        fi
    fi
done

# Docker health check (not just --version)
if command -v docker &> /dev/null; then
    echo -e "${BLUE}Verifying Docker with hello-world...${NC}"
    if docker run --rm hello-world &> /dev/null; then
        echo -e "${GREEN}Docker is working correctly.${NC}"
    else
        echo -e "${RED}❌ Docker is installed but failed to run hello-world. Is Docker Desktop running?${NC}"
    fi
fi

# npm health check
if command -v npm &> /dev/null; then
    echo -e "${BLUE}Running npm doctor...${NC}"
    npm doctor || echo -e "${RED}❌ npm doctor reported issues above.${NC}"
fi

echo -e "${GREEN}====================================="
echo -e " Setup Complete! Log saved to $LOG_FILE"
echo -e "=====================================${NC}"
