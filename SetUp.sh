#! /bin/zsh
set -e
SCRIPT_DIR=${0:A:h}
BIN_DIR=~/.local/bin
ZPLUG=~/.zsh

# ---------- pre-check: tools that must be installed via apt ----------
missing=()
for cmd in git zsh tmux curl tar; do
	command -v $cmd >/dev/null 2>&1 || missing+=($cmd)
done
if (( ${#missing[@]} > 0 )); then
	echo "[ERROR] missing: ${missing[*]}"
	echo "Please install them manually first:"
	echo "    sudo apt update && sudo apt install -y ${missing[*]}"
	exit 1
fi
command -v wl-copy >/dev/null 2>&1 || echo "[WARN] wl-copy not found (needed by imgclip): sudo apt install -y wl-clipboard"
command -v cc >/dev/null 2>&1 || echo "[WARN] no C compiler (needed by nvim-treesitter in LazyVim): sudo apt install -y build-essential"
mkdir -p $BIN_DIR
# config git
git config --global user.name "Dingisoul"
git config --global user.email "dingiso.oah@gmail.com"

# ---------- tmux ----------
cat > ~/.tmux.conf <<'TMUX'
#-- base settings --#
set -g default-terminal "tmux-256color"
set -g display-time 3000
set -g escape-time 0
set -g history-limit 65535
set -g base-index 1
set -g pane-base-index 1
setw -g mouse on
set -g set-clipboard on
set -g allow-passthrough on
set -g extended-keys on
set -g renumber-windows on
set -g focus-events on
TMUX

# cp imgclip
cp $SCRIPT_DIR/imgclip $BIN_DIR/
cp $SCRIPT_DIR/clip $BIN_DIR/

# ---------- rg / fd / zoxide / starship (prebuilt binaries from GitHub releases) ----------
case $(uname -m) in
	x86_64)        ARCH=x86_64 ;;
	aarch64|arm64) ARCH=aarch64 ;;
	*) echo "[ERROR] unsupported arch: $(uname -m)"; exit 1 ;;
esac

# install_gh_bin <bin> <owner/repo> <asset-regex>
install_gh_bin() {
	local bin=$1 repo=$2 pattern=$3 url tmp
	# only look at $BIN_DIR: it comes first in PATH, so an older system copy
	# (e.g. apt's fzf < 0.48 without `fzf --zsh`) won't shadow ours
	if [ -x $BIN_DIR/$bin ]; then
		echo "[SKIP] $bin already installed: $BIN_DIR/$bin"
		return 0
	fi
	url=$(curl -fsSL https://api.github.com/repos/$repo/releases/latest \
		| grep -o '"browser_download_url": *"[^"]*"' | cut -d'"' -f4 \
		| grep -E "$pattern" | sort -r | head -n1)
	if [ -z "$url" ]; then
		echo "[ERROR] no release asset of $repo matches $pattern"
		return 1
	fi
	echo "[INSTALL] $bin <- $url"
	tmp=$(mktemp -d)
	curl -fL --progress-bar "$url" | tar -xz -C $tmp
	install -m 755 "$(find $tmp -type f -name $bin | head -n1)" $BIN_DIR/$bin
	rm -rf $tmp
}

# musl (static) is preferred over gnu: "sort -r" puts musl first
install_gh_bin rg     BurntSushi/ripgrep  "${ARCH}-unknown-linux-(musl|gnu)\.tar\.gz$"
install_gh_bin fd     sharkdp/fd          "${ARCH}-unknown-linux-(musl|gnu)\.tar\.gz$"
install_gh_bin zoxide ajeetdsouza/zoxide  "${ARCH}-unknown-linux-musl\.tar\.gz$"
install_gh_bin starship starship/starship "starship-${ARCH}-unknown-linux-musl\.tar\.gz$"

# ---------- fzf: full repo in ~/.fzf (binary, fzf-tmux, preview script, man page, vim plugin) ----------
# `install --bin` only downloads the binary; it does not touch any shell rc file
if [ -d ~/.fzf/.git ]; then
	git -C ~/.fzf pull --ff-only -q || echo "[WARN] failed to update ~/.fzf"
else
	git clone --depth 1 https://github.com/junegunn/fzf ~/.fzf
fi
~/.fzf/install --bin
for f in fzf fzf-tmux fzf-preview.sh; do
	ln -sf ~/.fzf/bin/$f $BIN_DIR/$f
done
mkdir -p ~/.local/share/man/man1
ln -sf ~/.fzf/man/man1/*.1 ~/.local/share/man/man1/
# vim plugin (:FZF); fzf.vim etc. can build on top of it
if command -v vim >/dev/null 2>&1 && ! grep -qF 'rtp+=~/.fzf' ~/.vimrc 2>/dev/null; then
	printf '\n" LinuxSetUp: fzf vim plugin\nset rtp+=~/.fzf\n' >> ~/.vimrc
fi
# bash integration (one line, like zsh)
if ! grep -qF 'fzf --bash' ~/.bashrc 2>/dev/null; then
	printf '\n# LinuxSetUp: fzf key bindings & completion\n[ -x ~/.local/bin/fzf ] && eval "$(~/.local/bin/fzf --bash)"\n' >> ~/.bashrc
fi

# ---------- neovim (official release tarball -> ~/.local/nvim) ----------
NVIM_PKG=nvim-linux-$([ $ARCH = x86_64 ] && echo x86_64 || echo arm64)
if [ ! -x ~/.local/nvim/bin/nvim ]; then
	echo "[INSTALL] neovim <- $NVIM_PKG.tar.gz"
	tmp=$(mktemp -d)
	curl -fL --progress-bar https://github.com/neovim/neovim/releases/latest/download/$NVIM_PKG.tar.gz | tar -xz -C $tmp
	rm -rf ~/.local/nvim
	mv $tmp/$NVIM_PKG ~/.local/nvim
	rm -rf $tmp
else
	echo "[SKIP] neovim already installed: ~/.local/nvim"
fi
ln -sf ~/.local/nvim/bin/nvim $BIN_DIR/nvim

# tree-sitter CLI (needed by nvim-treesitter to build parsers; don't use the npm one)
if [ ! -x $BIN_DIR/tree-sitter ]; then
	echo "[INSTALL] tree-sitter CLI"
	curl -fL --progress-bar https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-$([ $ARCH = x86_64 ] && echo x64 || echo arm64).gz \
		| gunzip > $BIN_DIR/tree-sitter
	chmod 755 $BIN_DIR/tree-sitter
fi

# ---------- LazyVim (only if there is no nvim config yet) ----------
NVIM_CFG=~/.config/nvim
is_lazyvim() { grep -qs 'LazyVim/LazyVim' $NVIM_CFG/lua/config/lazy.lua; }
if [ ! -e $NVIM_CFG ]; then
	git clone --depth 1 https://github.com/LazyVim/starter $NVIM_CFG
	rm -rf $NVIM_CFG/.git
elif ! is_lazyvim; then
	echo "[SKIP] $NVIM_CFG exists and is not LazyVim; leaving it alone"
fi
if is_lazyvim; then
	# install plugins now instead of on first launch (log: ~/.cache/lazyvim-sync.log)
	echo "[INSTALL] LazyVim plugins (takes a minute) ..."
	mkdir -p ~/.cache
	$BIN_DIR/nvim --headless "+Lazy! sync" +qa >~/.cache/lazyvim-sync.log 2>&1 \
		|| echo "[WARN] LazyVim plugin install failed (see ~/.cache/lazyvim-sync.log); it retries when you open nvim"
fi

# ---------- zsh: zsh-autosuggestions (no oh-my-zsh; prompt is starship) ----------
# clone_or_update <owner/repo>  ->  $ZPLUG/<repo>
clone_or_update() {
	local dir=$ZPLUG/${1:t}
	if [ -d $dir ]; then
		git -C $dir pull --ff-only -q || echo "[WARN] failed to update $dir"
	else
		git clone --depth=1 https://github.com/$1 $dir
	fi
}
mkdir -p $ZPLUG
clone_or_update zsh-users/zsh-autosuggestions

# install our zsh config as a separate file; ~/.zshrc only gets one "source" line
ZSH_CONF=~/.config/zsh/linuxsetup.zsh
mkdir -p ${ZSH_CONF:h}
cp $SCRIPT_DIR/linuxsetup.zsh $ZSH_CONF
if ! grep -qF 'linuxsetup.zsh' ~/.zshrc 2>/dev/null; then
	printf '\n# LinuxSetUp (see %s)\n[[ -f %s ]] && source %s\n' \
		"$SCRIPT_DIR/linuxsetup.zsh" "${ZSH_CONF/#$HOME/~}" "${ZSH_CONF/#$HOME/~}" >> ~/.zshrc
	echo "[INFO] added source line to ~/.zshrc"
fi
if grep -q 'oh-my-zsh.sh\|powerlevel10k' ~/.zshrc; then
	echo "[WARN] ~/.zshrc still loads oh-my-zsh / powerlevel10k; remove those lines to avoid conflicts"
fi

echo "[DONE] open a new terminal (use a Nerd Font for starship icons; try: starship preset -l)"

# ---------- switch default shell to zsh (last step; asks for your password) ----------
if [ "${SHELL:t}" != zsh ]; then
	chsh -s "$(command -v zsh)" || echo "[WARN] chsh failed, run manually: chsh -s $(command -v zsh)"
fi
