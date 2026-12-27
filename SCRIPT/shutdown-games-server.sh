#!/bin/bash

# Check required argument
if [ -z "$1" ]; then
    echo "Usage: $0 <ip_or_hostname> [port] [user]"
    exit 1
fi

REMOTE_HOST="$1"
REMOTE_PORT="${2:-22}"
REMOTE_USER="${3:-root}"
MINECRAFT_CONTAINER_NAME="${4:-minecraft-atm}"

if ping -c 2 -W 2 "$REMOTE_HOST" > /dev/null 2>&1; then

    ssh -o "StrictHostKeyChecking=no" -p "$REMOTE_PORT" "$REMOTE_USER"@"$REMOTE_HOST" \
        bash -s -- "$MINECRAFT_CONTAINER_NAME" <<'REMOTE_SCRIPT'
    MINECRAFT_CONTAINER_NAME="$1"

    shutdown -c

    if docker inspect -f '{{.State.Running}}' "$MINECRAFT_CONTAINER_NAME" 2>/dev/null | grep -qx true; then

        # If there are players online, send a warning message and wait for 5 minutes before shutting down
        PLAYERS_LIST=$(docker exec -u 1000 "$MINECRAFT_CONTAINER_NAME" rcon-cli list)
        NB_PLAYERS=$(echo "$PLAYERS_LIST" | sed -n 's/^There are \([0-9]\+\) of a max of [0-9]\+ players online.*$/\1/p')
        echo "Nombre de joueurs : $NB_PLAYERS"
        if [ "$NB_PLAYERS" -ne 0 ]; then
            TIMER_BEFORE_SHUTDOWN=300  # 5 minutes
            while [ $TIMER_BEFORE_SHUTDOWN -gt 0 ]; do
                docker exec -u 1000 "$MINECRAFT_CONTAINER_NAME" \
                    mc-send-to-console msg @a "Backup dans $((TIMER_BEFORE_SHUTDOWN / 60)) minute(s), puis extinction"
                sleep 60
                TIMER_BEFORE_SHUTDOWN=$((TIMER_BEFORE_SHUTDOWN - 60))
            done
        fi

        # Save the world
        docker exec -u 1000 "$MINECRAFT_CONTAINER_NAME" \
            mc-send-to-console save-all
        
        # Start the backup process and wait for it to complete
        docker exec -u 1000 "$MINECRAFT_CONTAINER_NAME" \
            mc-send-to-console simplebackups backup start
        backup_start=$(date +%s)
        while docker inspect -f '{{.State.Running}}' "$MINECRAFT_CONTAINER_NAME" 2>/dev/null | grep -qx true \
            && ! docker logs --since "$backup_start" "$MINECRAFT_CONTAINER_NAME" 2>&1 \
                | grep -Eq 'Backup completed in [^ ]+min \([^)]*\)'
        do
            sleep 15
        done

        # Wait for 1 minute before shutting down the server if there are players online
        if [ "$NB_PLAYERS" -ne 0 ]; then
            docker exec -u 1000 "$MINECRAFT_CONTAINER_NAME" \
                mc-send-to-console msg @a "Extinction dans 1 minute"
            sleep 60
        fi
    else
        echo "$MINECRAFT_CONTAINER_NAME is not running"
    fi

    sudo shutdown 1
REMOTE_SCRIPT
else
    echo "$REMOTE_HOST unreachable by ping, already powered off or there is a network issue."
fi