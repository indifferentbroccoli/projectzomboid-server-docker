#!/bin/bash
# shellcheck source=scripts/functions.sh
source "/home/steam/server/functions.sh"
source "/home/steam/server/restart.sh"

LogAction "Set file permissions"

#checking top level folders and all internal folders to catch any issues on upgrade. 
if [ -n "$(find /project-zomboid /project-zomboid-config ! -writable -print -quit 2>/dev/null)" ]; then
  LogError "Folders ./server-files ./server-data are not writable by user $(id -u):$(id -g)"
  LogError "Give the folder you mounted to that user, e.g. sudo chown -R $(id -u):$(id -g) ./server-files ./server-data"
  exit 1
fi

cat /branding

if [ ! -f "/project-zomboid/start-server.sh" ]; then
    LogWarn "start-server.sh not found in server-files, forcing install regardless of UPDATE_ON_START"
    install
elif [ "${UPDATE_ON_START:-true}" = "true" ]; then
    install
else
    LogWarn "UPDATE_ON_START is set to false, skipping server update from Steam"
fi

# Configure memory settings
configure_memory

# Append extra VM args if specified
configure_vm_args

# Create lowercase symlinks for mods if enabled
fix_mod_case

# shellcheck disable=SC2317
term_handler() {
    stopping=true
    if ! shutdown_server; then
        # Does not save
        kill -SIGTERM "$(pidof ProjectZomboid64)"
    fi
    tail --pid="$killpid" -f 2>/dev/null
}

trap 'term_handler' SIGTERM

# Check config for warnings
check_admin_password

if [ "${AUTO_MOD_UPDATE:-false}" = "true" ] || [ -n "$HTTP_URL" ]; then
    LogInfo "Starting mod update loop"
    mod_update_loop &
    updatelooppid="$!"
fi

# Start the server
./start.sh &

# Process ID of su
killpid="$!"
wait "$killpid"
exit_code=$?

if [ "$stopping" != true ]; then
    LogError "Server exited unexpectedly or /quit was called."
    exit 1
fi

exit "$exit_code"