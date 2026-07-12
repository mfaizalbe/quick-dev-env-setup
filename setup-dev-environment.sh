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
    fi

    echo -e "${YELLOW}Updating Homebrew...${NC}"
    brew update

    echo -e "${YELLOW}Installing tools from Brewfile...${NC}"
    brew bundle --file ./Brewfile

elif [[ "$OS" == "Linux" ]]; then
    echo -e "${YELLOW}Running Linux / WSL setup...${NC}"

    # Install Homebrew if missing
    if ! command -v brew &> /dev/null; then
        echo -e "${YELLOW}Installing Homebrew (Linux)...${NC}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

        # Load brew environment (Linux only)
        eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
    fi

    echo -e "${YELLOW}Updating Homebrew...${NC}"
    brew update

    echo -e "${YELLOW}Installing tools from Brewfile (no cask)...${NC}"
    brew bundle --file ./Brewfile --no-cask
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
fi

# ---------------------------
# Verification
# ---------------------------
echo -e "${YELLOW}Running Verification...${NC}"
commands=("git" "docker" "aws" "terraform" "node" "python3" "kubectl" "helm" "code")

for cmd in "${commands[@]}"; do
    echo -e "${BLUE}Checking $cmd...${NC}"
    if command -v $cmd &> /dev/null; then
        echo -e "${GREEN}$cmd is installed at: $(which $cmd)${NC}"
        $cmd --version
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

echo -e "${GREEN}====================================="
echo -e " Setup Complete! Log saved to $LOG_FILE"
echo -e "=====================================${NC}"
