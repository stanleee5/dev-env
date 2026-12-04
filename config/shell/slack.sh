# slack "message" — send a notification to Slack. Works in both bash and zsh.
#
# Credentials are read from ~/.slack.env (empty template created at install
# time; fill it in per machine — never commit real values):
#   SLACK_BOT_TOKEN + SLACK_CHANNEL_ID  → chat.postMessage API with threading:
#     the first call in a shell posts a thread anchor, later calls in the same
#     shell reply into that thread (so concurrent jobs don't interleave).
#   SLACK_WEBHOOK_URL only              → incoming webhook (no thread support).
#
#   slack -n "message"  → drop the current shell's thread and start a new one.

slack() {
    # Lazy-load credentials so a freshly filled ~/.slack.env works without a
    # new shell; values already exported in the environment take precedence.
    local env_file="${SLACK_ENV_FILE:-$HOME/.slack.env}"
    if [ -z "${SLACK_BOT_TOKEN:-}${SLACK_WEBHOOK_URL:-}" ] && [ -f "$env_file" ]; then
        . "$env_file"
    fi

    if [ "$1" = "-n" ]; then
        unset _SLACK_THREAD_TS
        shift
    fi
    local message="$1"
    # Trim trailing whitespace/newlines (portable bash/zsh expansion)
    message="${message%"${message##*[![:space:]]}"}"

    local host_name curr_time curr_path payload
    host_name=$(hostname)
    curr_time=$(date "+%Y-%m-%d %H:%M:%S")
    curr_path=$(pwd)

    # Keep the body in the main message and host/time/path in an attachment.
    # Build with jq so quotes/newlines in the message can't break the JSON.
    payload=$(jq -n --arg msg "$message" --arg host "$host_name" \
                    --arg time "$curr_time" --arg path "$curr_path" '
    {
        text: $msg,
        attachments: [
            {
                color: "#FF69B4",
                mrkdwn_in: ["text"],
                text: ("*Server:* " + $host + "\n*Time:* " + $time + "\n*Path:* " + $path)
            }
        ]
    }')

    if [ -n "${SLACK_BOT_TOKEN:-}" ] && [ -n "${SLACK_CHANNEL_ID:-}" ]; then
        local api_payload response
        api_payload=$(jq -n --argjson base "$payload" \
            --arg channel "$SLACK_CHANNEL_ID" --arg thread "${_SLACK_THREAD_TS:-}" '
            $base + {channel: $channel}
                  + (if $thread != "" then {thread_ts: $thread} else {} end)')
        response=$(curl -s -X POST \
            -H "Authorization: Bearer $SLACK_BOT_TOKEN" \
            -H 'Content-type: application/json; charset=utf-8' \
            --data "$api_payload" "https://slack.com/api/chat.postMessage")
        if [ "$(printf '%s' "$response" | jq -r '.ok')" != "true" ]; then
            echo "slack: API error: $(printf '%s' "$response" | jq -r '.error // "unknown"')" >&2
            return 1
        fi
        # Remember the first message's ts so later calls thread under it.
        # Plain assignment (no local/typeset) is global in both bash and zsh.
        if [ -z "${_SLACK_THREAD_TS:-}" ]; then
            _SLACK_THREAD_TS="$(printf '%s' "$response" | jq -r '.ts')"
        fi
    elif [ -n "${SLACK_WEBHOOK_URL:-}" ]; then
        curl -s -X POST -H 'Content-type: application/json' \
            --data "$payload" "$SLACK_WEBHOOK_URL" > /dev/null
    else
        echo "slack: no credentials — fill in $env_file (SLACK_BOT_TOKEN + SLACK_CHANNEL_ID, or SLACK_WEBHOOK_URL)" >&2
        return 1
    fi
}
