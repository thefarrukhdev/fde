# =============================================================================
# Bash Configuration
# =============================================================================

# Load user-local customizations if present
if [ -f ~/.bashrc_custom ]; then
    source ~/.bashrc_custom
fi

alias chats='agy-sessions'

if [ -f /usr/share/nvm/init-nvm.sh ]; then
    source /usr/share/nvm/init-nvm.sh
fi
