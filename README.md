# LinuxSetUp
The SetUp-shell-script for Linux when first use 


First Install the following applications 
**git zsh tmux curl tar** (SetUp.sh checks these first; rg/fd/fzf/zoxide are downloaded automatically into ~/.local/bin)
Second add your ssh-keys to the github settings 
```bash
ssh-keygen -t ecdsa -b 521 
```
Last Execute the command to install all the applications
```bash
chmod +x SetUp.sh
./SetUp.sh
```

The zsh config lives in `linuxsetup.zsh` (this repo). `SetUp.sh` installs it as
`~/.config/zsh/linuxsetup.zsh` and appends a single `source` line to `~/.zshrc`,
so existing content in `~/.zshrc` is kept. Re-run `SetUp.sh` after editing `linuxsetup.zsh`.
