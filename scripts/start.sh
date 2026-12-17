#!/bin/bash
# shellcheck source=scripts/functions.sh
source "/home/steam/server/functions.sh"

# Configure RCON settings
LogAction "Configuring RCON settings"
cat >/home/steam/server/rcon.yml  <<EOL
default:
  address: "127.0.0.1:${RCON_PORT}"
  password: "${RCON_PASSWORD}"
EOL

config_file="$CONFIG_DIR/Server/${SERVER_NAME:-servertest}.ini"
mkdir -p "$(dirname "$config_file")"
touch "$config_file"

set_ini_if_set() {
    if [ -n "$2" ]; then
        set_ini_value "$config_file" "$1" "$2"
    fi
}

set_ini_if_set DefaultPort "${DEFAULT_PORT}"
set_ini_if_set UDPPort "${UDP_PORT}"
set_ini_if_set RCONPort "${RCON_PORT}"
set_ini_if_set RCONPassword "${RCON_PASSWORD}"
set_ini_if_set MaxPlayers "${MAX_PLAYERS}"

cd /project-zomboid || exit

LogAction "Starting server"
args=(-cachedir="$CONFIG_DIR")

add_arg() {
    if [ -n "$2" ]; then
        args+=("$1" "$2")
    fi
}

add_arg -adminusername "$ADMIN_USERNAME"
add_arg -adminpassword "$ADMIN_PASSWORD"
add_arg -port "$DEFAULT_PORT"
add_arg -udpport "$UDP_PORT"
add_arg -servername "$SERVER_NAME"

if [[ ! "${USE_STEAM,,}" == "true" ]]; then
    args+=(-nosteam)
fi

./start-server.sh "${args[@]}"