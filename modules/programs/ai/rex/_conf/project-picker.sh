#!/usr/bin/env bash
set -euo pipefail

script_name=${0##*/}
sessions_file=
client_id=
picker_session=
paths=()

usage() {
	cat <<EOF
Usage: $script_name --sessions-file FILE --client ID --session ID [-p PATH]...

Select an existing Rex session or create one from a directory.
EOF
}

die() {
	printf '%s: %s\n' "$script_name" "$1" >&2
	exit 1
}

parse_params() {
	while (($#)); do
		case "$1" in
		-h | --help)
			usage
			exit 0
			;;
		--sessions-file)
			(($# >= 2)) || die "$1 requires a file"
			sessions_file=$2
			shift
			;;
		--client)
			(($# >= 2)) || die "$1 requires a client ID"
			client_id=$2
			shift
			;;
		--session)
			(($# >= 2)) || die "$1 requires a session ID"
			picker_session=$2
			shift
			;;
		-p | --path)
			(($# >= 2)) || die "$1 requires a path"
			paths+=("$2")
			shift
			;;
		*) die "unexpected argument: $1" ;;
		esac

		shift
	done

	[[ -n "$sessions_file" ]] || die '--sessions-file is required'
	[[ -n "$client_id" ]] || die '--client is required'
	[[ -n "$picker_session" ]] || die '--session is required'
}

show_sessions() {
	jq -r '
        .[]
        | select(.id != null and .id != "")
        | [
            .id,
            ("Session: " + ((.title // "") | gsub("[\r\n\t]"; " ")))
          ]
        | join("\t")
    ' "$sessions_file"
}

show_directory() {
	local directory=$1
	local title=$directory

	case "$directory" in
	"$HOME") title='~' ;;
	"$HOME"/*) title="~${directory#"$HOME"}" ;;
	esac

	printf 'dir:%s\t%s\n' "$directory" "$title"
}

show_directories() {
	local roots=()
	local directory

	for directory in "${paths[@]}"; do
		[[ -d "$directory" ]] || continue

		roots+=("$directory")
		show_directory "$directory"
	done

	((${#roots[@]})) || return 0

	fd --hidden --type directory \
		--exclude venv \
		--exclude .venv \
		--exclude .git \
		--full-path --color never --print0 \
		. "${roots[@]}" |
		while IFS= read -r -d '' directory; do
			show_directory "$directory"
		done
}

candidates() {
	show_sessions
	show_directories
}

close_picker() {
	local block=${REX_BLOCK:-}
	local layer args

	[[ -n "$block" ]] || return 0

	layer=$(rex api call -s "$picker_session" session.view |
		jq -er --arg block "$block" '
            [
                .windows[]?.layers[]?
                | select(.kind == "floating")
                | select(any(.blocks[]?; .block_id == $block))
                | .layer_id
            ][0]
        ') || return 1

	args=$(jq -cn --arg layer "$layer" '{layer_id: $layer}')

	rex api call -s "$picker_session" session.close_layer "$args" >/dev/null
}

cleanup() {
	rm -f -- "$sessions_file"
	close_picker >/dev/null 2>&1 || true
}

resolve_session() {
	local target=$1
	local args result

	case "$target" in
	rex:*)
		printf '%s\n' "${target#rex:}"
		;;
	dir:*)
		args=$(jq -cn --arg directory "${target#dir:}" '
                {directory: $directory, show: false}
            ')

		result=$(rex -C "$client_id" do project_session \
			--args "$args" --json)

		jq -er '.session_id' <<<"$result"
		;;
	*)
		die "unexpected target: $target"
		;;
	esac
}

switch_session() {
	local session_id=$1
	local args

	args=$(jq -cn \
		--arg client "$client_id" \
		--arg session "$session_id" '
        {
            client_id: $client,
            action: "session.select",
            args: {session_id: $session}
        }
    ')

	rex api call client.perform "$args" >/dev/null
}

main() {
	parse_params "$@"
	trap cleanup EXIT

	local selection target session_id

	if ! selection=$(fzf \
		--no-multi \
		--delimiter=$'\t' \
		--with-nth=2.. \
		--layout=default \
		--bind "ctrl-n:down,ctrl-p:up,ctrl-y:accept" \
		--prompt='Project > ' \
		--header='Select a session or directory · Esc to cancel' \
		< <(candidates)); then
		exit 0
	fi

	target=${selection%%$'\t'*}
	session_id=$(resolve_session "$target")

	switch_session "$session_id"
}

main "$@"
