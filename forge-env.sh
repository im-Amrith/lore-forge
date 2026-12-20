# Source before forge commands: loads the Forge CLI login from ../.env (never printed).
# ../.env needs two lines:  forge_email=<Atlassian account email>  and  atlassian_api=<API token>
_lore_env="$(dirname "${BASH_SOURCE[0]}")/../.env"
export FORGE_EMAIL="$(grep -E '^forge_email=' "$_lore_env" | cut -d= -f2- | tr -d '\r" ')"
export FORGE_API_TOKEN="$(grep -E '^atlassian_api=' "$_lore_env" | cut -d= -f2- | tr -d '\r" ')"
unset _lore_env
