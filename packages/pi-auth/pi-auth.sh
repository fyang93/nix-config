#!/usr/bin/env bash
set -euo pipefail
umask 077

die() {
  printf 'pi-auth: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage: pi-auth [command]

  save NAME        Save the current login as auth.NAME.json
  switch [NAME]    Switch accounts (default: choose with fzf)
  list             List saved accounts (* = current)
  current          Print the matching account name
  rename OLD NEW   Rename a saved account
  remove NAME      Delete a saved account after confirmation
  help             Show this help

Log in with /login before each save. Each file includes all providers.
Close Pi before switching. Run save again if a refresh cannot be identified.
EOF
}

valid_name() {
  [[ $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]]
}

confirm() {
  local answer
  read -r -p "$1 [y/N] " answer || die "Confirmation required: $1"
  [[ $answer == [yY] ]] || exit 0
}

validate_auth() {
  [[ -f $1 && ! -L $1 ]] || die "Not a regular file: $1"
  jq -se 'length == 1 and (.[0] | type == "object")' "$1" >/dev/null 2>&1 ||
    die "Expected a JSON object in $1"
}

# Never link the files: Pi writes to auth.json in place during /login.
copy_auth() {
  cp -- "$1" .pi-auth.lock/next
  chmod 600 .pi-auth.lock/next
  mv -Tf .pi-auth.lock/next "$2"
}

lock_pi() {
  # Pi uses this same directory lock. Never hold it while waiting for input.
  mkdir auth.json.lock 2>/dev/null || die "Pi authentication is busy; retry after closing Pi"
  pi_locked=true
}

cleanup() {
  if [[ $pi_locked == true ]]; then rmdir auth.json.lock; fi
  rm -f .pi-auth.lock/{current,next}
  rmdir .pi-auth.lock
}

# Only token fields may change. A Codex accountId can identify a workspace,
# so also compare the subject when the access token carries one.
match_account() {
  jq -rs '
    def nonempty: type == "string" and length > 0;
    def subject:
      if (.access | split(".") | length) == 3 then
        .access | split(".")[1] | gsub("-"; "+") | gsub("_"; "/")
        | @base64d | fromjson | .sub
      else null end;
    def refresh_of($old; $provider):
      .type == "oauth" and (.access | nonempty)
      and (del(.access,.refresh,.expires) == ($old | del(.access,.refresh,.expires)))
      and ((.expires // 0) >= ($old.expires // 0))
      and (
        ((.refresh | nonempty) and .refresh == $old.refresh)
        or ($provider == "openai-codex" and (.accountId | nonempty)
            and (.refresh | nonempty) and subject == ($old | subject))
      );
    .[0] as $live | .[1] as $saved |
    if length != 2 or ($saved | type) != "object" then empty
    elif $live == $saved then "exact"
    elif ($live | keys) == ($saved | keys) and
      all($live | keys[]; . as $p |
        $live[$p] == $saved[$p] or ($live[$p] | refresh_of($saved[$p]; $p)))
    then "refresh" else empty end
  ' .pi-auth.lock/current "$1" 2>/dev/null
}

load_accounts() {
  local file name match
  local -a exact=() refreshed=()
  accounts=()
  current=''
  sync=false
  has_login=false
  if [[ -e auth.json ]]; then
    [[ -f auth.json ]] || die "Not a regular file: auth.json"
    cp auth.json .pi-auth.lock/current
    validate_auth .pi-auth.lock/current
    if jq -e 'length > 0' .pi-auth.lock/current >/dev/null; then has_login=true; fi
  fi
  for file in auth.*.json; do
    [[ -f $file && ! -L $file ]] || continue
    name=${file#auth.}
    name=${name%.json}
    valid_name "$name" || continue
    accounts+=("$name")
    [[ $has_login == true ]] || continue
    match=$(match_account "$file") || continue
    case "$match" in
      exact) exact+=("$name") ;;
      refresh) refreshed+=("$name") ;;
    esac
  done
  if (( ${#exact[@]} == 1 )); then
    current=${exact[0]}
  elif (( ${#exact[@]} == 0 && ${#refreshed[@]} == 1 )); then
    current=${refreshed[0]}
    sync=true
  fi
}

list_accounts() {
  local name marker
  for name in "${accounts[@]}"; do
    marker=' '
    if [[ $name == "$current" ]]; then marker='*'; fi
    printf '%s %s\n' "$marker" "$name"
  done
}

cmd=${1:-switch}
if (( $# )); then shift; fi
case "$cmd" in
  help|-h|--help) usage; exit 0 ;;
  list|current) (( $# == 0 )) || die "Usage: pi-auth $cmd" ;;
  switch) (( $# <= 1 )) || die "Usage: pi-auth switch [NAME]" ;;
  save|remove) (( $# == 1 )) || die "Usage: pi-auth $cmd NAME" ;;
  rename) (( $# == 2 )) || die "Usage: pi-auth rename OLD NEW" ;;
  *) usage >&2; exit 1 ;;
esac
for name in "$@"; do
  valid_name "$name" || die "Invalid account name: $name"
done

agent_dir=${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}
agent_dir=${agent_dir/#\~\//$HOME/}
CDPATH='' cd -- "$agent_dir" || die "Log in with /login in Pi first"
[[ ! -L auth.json ]] || die "Refusing a symlinked auth.json"
pi_locked=false
mkdir .pi-auth.lock 2>/dev/null || die "Cannot acquire $PWD/.pi-auth.lock; is pi-auth already running?"
trap cleanup EXIT

case "$cmd" in
  save)
    file="auth.$1.json"
    [[ ! -L $file ]] || die "Refusing a symlink: $file"
    if [[ -e $file ]]; then
      [[ -f $file ]] || die "Not a regular file: $file"
      confirm "Overwrite saved account '$1'?"
    fi
    lock_pi
    validate_auth auth.json
    jq -e 'length > 0' auth.json >/dev/null || die "Log in with /login in Pi first"
    copy_auth auth.json "$file"
    printf 'Saved: %s\n' "$1"
    exit 0
    ;;
  rename)
    validate_auth "auth.$1.json"
    [[ ! -e auth.$2.json && ! -L auth.$2.json ]] || die "Account already exists: $2"
    mv -T "auth.$1.json" "auth.$2.json"
    printf 'Renamed: %s -> %s\n' "$1" "$2"
    exit 0
    ;;
esac

load_accounts
case "$cmd" in
  current)
    [[ -n $current ]] || die "No unique match; use 'pi-auth save NAME' to save this login"
    printf '%s\n' "$current"
    ;;
  list) list_accounts ;;
  remove)
    file="auth.$1.json"
    [[ -f $file && ! -L $file ]] || die "Unknown account: $1"
    if [[ -n $current && $file -ef auth.$current.json ]]; then die "Cannot remove the current account"; fi
    confirm "Delete saved account '$1'?"
    rm -- "$file"
    printf 'Removed: %s\n' "$1"
    ;;
  switch)
    if (( $# )); then
      name=$1
    else
      (( ${#accounts[@]} )) || die "No saved accounts; run 'pi-auth save NAME' first"
      selection=$(list_accounts | fzf --no-multi --prompt='Pi account > ' --header='* current · Enter switch · Esc cancel') || {
        status=$?
        case "$status" in 1|130) exit 0 ;; *) exit "$status" ;; esac
      }
      name=${selection:2}
      valid_name "$name" || die "Invalid selection"
    fi
    file="auth.$name.json"
    validate_auth "$file"
    jq -e 'length > 0' "$file" >/dev/null || die "Empty account: $name"
    if [[ $has_login == true && -z $current ]]; then
      confirm "Cannot identify current login. Switch without saving it? (Use 'pi-auth save NAME' to keep it.)"
    fi

    lock_pi
    [[ ! -L auth.json ]] || die "Refusing a symlinked auth.json"
    if [[ -e auth.json || -e .pi-auth.lock/current ]]; then
      jq -se 'length == 2 and .[0] == .[1]' .pi-auth.lock/current auth.json >/dev/null 2>&1 ||
        die "Login changed while selecting; retry"
    fi
    if [[ $sync == true ]]; then
      copy_auth .pi-auth.lock/current "auth.$current.json"
      printf 'Updated tokens: %s\n' "$current"
    fi
    copy_auth "$file" auth.json
    printf 'Switched to: %s\n' "$name"
    ;;
esac
