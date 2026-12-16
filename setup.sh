#!/bin/bash

# Install dependancies
sudo apt update
sudo apt install npm fd-find ripgrep build-essential libreadline-dev unzip python3-venv -y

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

