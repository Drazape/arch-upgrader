#!/usr/bin/fish

for operation in refresh sysupgrade
    systemctl --quiet -- is-failed 'pacman-update@'{$operation}'.service' &&
        set --function --append -- failures {$operation}
end

# Configuration
## Individual
if set --query --function -- failures
    set --function -- actions 'logs=Show Logs'
    set --function -- title "$failures"
else
    echo -- 'No failures'
    return 1
end

if path is --type=file -- /var/lib/pacman/db.lck # Overwrites
    set --function -- actions 'unlock_and_retry=Unlock & Retry'
    set --function -- title 'Locked Database'
end

## Common
set -qf actions &&
    set --function -- actions '--action='{$actions}
set -qf title &&
    set --function -- title 'Update failed: '"$title"

notify-send --icon='system-software-update' --app-name='System Update' --urgency=critical {$title} {$actions} |
    read --function -- response

# Actions
switch {$response}
    case logs
        echo -- 'Showing logs'
        kgx --title='Logs: '"$failures" --command='journalctl --this-boot --since=-1h30min --unit=pacman-update@'"$failures"'.service'
    case unlock_and_retry
        echo -- 'Unlocking database'
        systemctl -- start pacman-update_unlock-database.service

        echo -- 'Retrying update'
        systemctl -- start pacman-update.target
    case *
        echo -- 'Action not taken'
end
