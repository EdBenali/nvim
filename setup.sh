#!/bin/bash

install_mac() {
    # Install Homebrew
    if ! command -v brew >/dev/null 2>&1; then
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv)"
    fi

    # Install nvim and dependancies, leaving any that are already installed at their current version
    # node and python are needed by mason to install the language servers,
    # tree-sitter-cli by nvim-treesitter to build the parsers
    export HOMEBREW_NO_INSTALL_UPGRADE=1
    brew install neovim git ripgrep fd tree-sitter-cli lua luarocks

    # Keep a Homebrew python already installed, so python3 is not moved to a newer version
    if ! brew list --formula | grep -q '^python@'; then
        brew install python
    fi

    # Keep a node already on the PATH (e.g. from nvm)
    if ! command -v node >/dev/null 2>&1; then
        brew install node
    fi
}

install_linux() {
    # Install dependancies
    sudo apt update
    sudo apt install npm fd-find ripgrep build-essential libreadline-dev unzip python3-venv wl-clipboard -y 
    sudo npm install -g tree-sitter-cli

    # Install Lua 5.4
    if [ ! -f /usr/local/bin/lua ]; then
        curl -L -R -O https://www.lua.org/ftp/lua-5.4.7.tar.gz
        tar zxf lua-5.4.7.tar.gz
        cd lua-5.4.7
        make linux test
        sudo make install
        cd ..
        rm lua-5.4.7.tar.gz; rm lua-5.4.7 -r
    fi

    # Install LuaRocks 3.11.1
    if [ ! -f /usr/local/bin/luarocks ]; then
        wget https://luarocks.org/releases/luarocks-3.11.1.tar.gz
        tar zxpf luarocks-3.11.1.tar.gz
        cd luarocks-3.11.1
        ./configure --with-lua-include=/usr/local/include
        make
        sudo make install
        cd ..
        rm luarocks-3.11.1.tar.gz; rm luarocks-3.11.1 -r
    fi

    # Install nvim 0.13.0
    NVIM_ARCHIVE="nvim-linux-$(uname -m | sed 's/aarch64/arm64/')"
    if [ ! -x "/opt/$NVIM_ARCHIVE/bin/nvim" ]; then
        curl -L -R -O "https://github.com/neovim/neovim/releases/download/v0.13.0/$NVIM_ARCHIVE.tar.gz"
        sudo rm -rf "/opt/$NVIM_ARCHIVE"
        sudo tar -C /opt -xzf "$NVIM_ARCHIVE.tar.gz"
        sudo ln -sf "/opt/$NVIM_ARCHIVE/bin/nvim" /usr/local/bin/nvim
        rm "$NVIM_ARCHIVE.tar.gz"
    fi
}

install_arch() {
    # --needed skips packages that are already up to date
    sudo pacman -Syu --needed --noconfirm \
        neovim git ripgrep fd tree-sitter-cli lua luarocks \
        nodejs npm python base-devel unzip curl wget wl-clipboard || exit 1
}

case "$(uname -s)" in
    Darwin) install_mac ;;
    Linux)
        if [ -f /etc/arch-release ]; then
            install_arch
        elif command -v apt >/dev/null 2>&1; then
            install_linux
        else
            echo "Unsupported Linux distro: needs apt or Arch" >&2
            exit 1
        fi
        ;;
    *) echo "Unsupported OS: $(uname -s)" >&2; exit 1 ;;
esac

# Install the plugins pinned in lazy-lock.json, then the language servers
nvim --headless "+Lazy! restore" +qa
nvim --headless \
    -c "MasonInstall pyrefly ruff vtsls biome rust-analyzer lua-language-server bash-language-server clangd" \
    -c qall
