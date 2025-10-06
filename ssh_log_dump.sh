#!/usr/bin/env bash
# ssh+bash -> CSV (concise)
set -euo pipefail; IFS=$'\n\t'
O=${1:-ssh_bash.csv}; SINC=0
[[ "${2:-}" == "--since" && -n "${3:-}" ]] && SINC=$(date -d "$3" +%s)

q(){ local s=${1//$'\n'/ }; s=${s//\"/\"\"}; printf '"%s"' "$s"; }
iso(){ date -u -d "@$1" +%FT%TZ 2>/dev/null || echo ""; }

echo 'event_time,category,user,src_ip,pid_or_sess,command_or_message,source_file,notes' >"$O"

A=""; [[ -r /var/log/auth.log ]] && A=/var/log/auth.log || [[ -r /var/log/secure ]] && A=/var/log/secure || true
if [[ -n "$A" ]]; then
  awk -v sinc="$SINC" -v src="$A" '
  function ts(m,d,t){ cmd=sprintf("date -d \"%s %s %s\" +%%s",m,d,t); cmd|getline r; close(cmd); return r?r:0 }
  function out(ep,cat,user,ip,pid,msg){ if(sinc && ep<sinc) next; printf "%s,%s,%s,%s,%s,%s,%s,%s\n",
    strftime("%Y-%m-%dT%H:%M:%SZ",ep), q(cat), q(user), q(ip), q(pid), q(msg), q(src), q("authlog") }
  function q(s){ gsub(/\r|\n/," ",s); gsub(/"/,"\"\"",s); return "\"" s "\"" }
  {
    m=$1; d=$2; t=$3; ep=ts(m,d,t); hdr=$4; pid=""; match(hdr,/sshd\[([0-9]+)\]:/,a)?pid=a[1]:pid="";
    msg=""; for(i=5;i<=NF;i++) msg=msg (i>5?" ":"") $i
    if(match(msg,/^Accepted (password|publickey) for ([^ ]+) from ([0-9.]+)/,a)) out(ep,"SSH_LOGIN",a[2],a[3],pid,"Accepted " a[1])
    else if(match(msg,/^Failed password for (invalid user )?([^ ]+) from ([0-9.]+)/,a)) out(ep,"SSH_FAILED",a[2],a[3],pid,"Failed password")
    else if(match(msg,/session opened for user ([^ ]+)/,a)) out(ep,"SSH_SESSION_OPEN",a[1],"",pid,"session opened")
    else if(match(msg,/session closed for user ([^ ]+)/,a)) out(ep,"SSH_SESSION_CLOSE",a[1],"",pid,"session closed")
    else if(match(msg,/Received disconnect from ([0-9.]+)/,a)) out(ep,"SSH_LOGOUT","",a[1],pid,"disconnect")
    else if(match(msg,/Connection closed by ([0-9.]+)/,a)) out(ep,"SSH_LOGOUT","",a[1],pid,"connection closed")
  }' "$A" >>"$O"
fi

# users: UID>=1000 bash shells + root
M=$(mktemp); trap 'rm -f "$M"' EXIT
getent passwd | awk -F: '$3>=1000 && $7~/bash/ {print $1":"$6}'; getent passwd root | awk -F: '{print "root:"$6}' \
  | sort -u >"$M"

while IFS=: read -r U H; do
  for F in "$H/.bash_history" "$H/.zhistory" "$H/.history"; do
    [[ -r "$F" ]] || continue
    LE=0
    while IFS= read -r L || [[ -n "$L" ]]; do
      if [[ "$L" =~ ^#([0-9]{9,})$ ]]; then LE="${BASH_REMATCH[1]}"; continue; fi
      [[ -z "${L// }" ]] && continue
      EP=$([[ $LE -gt 0 ]] && echo "$LE" || stat -c %Y "$F" 2>/dev/null || date +%s)
      [[ $SINC -gt 0 && $EP -lt $SINC ]] && { LE=0; continue; }
      printf '%s,%s,%s,%s,%s,%s,%s,%s\n' \
        "$(iso "$EP")" '"BASH_CMD"' "$(q "$U")" '""' '""' "$(q "$L")" "$(q "$F")" '"history"' >>"$O"
      LE=0
    done <"$F"
  done
done <"$M"

echo "[ok] wrote $O"
