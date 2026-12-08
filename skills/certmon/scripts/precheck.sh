#!/usr/bin/env bash
# precheck.sh - what each name looks like from the outside, before it is added
# to certmon. Answers the two questions that decide the target type:
#
#   does it answer TLS on 443?   -> yes: a tls target is worth adding
#                                   no:  only a domain (registration) target
#   when does the registration end, and how many days is that?
#
# Usage: precheck.sh example.com another.org ...
# Only reads public data: DNS, one TCP connect, RDAP, or WHOIS for .cn.
set -u

[ $# -eq 0 ] && { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

RESOLVER=${RESOLVER:-223.5.5.5}   # AliDNS: answers even for a parked .cn zone
WHOIS_TIMEOUT=8

# Registration expiry. RDAP first (structured, no scraping); .cn publishes no
# RDAP service at all, so the registry WHOIS answer is the only source.
# rdap.org rate-limits parallel callers, so one retry before giving up: an
# empty answer means "unknown, ask again", never "no expiry date".
expiry_of() {
	local d=$1 body attempt
	for attempt in 1 2; do
		body=$(curl -sL --max-time 12 -H 'Accept: application/rdap+json' \
			"https://rdap.org/domain/$d" 2>/dev/null)
		if [ -n "$body" ] && printf '%s' "$body" | jq -e 'has("events")' >/dev/null 2>&1; then
			printf '%s' "$body" | jq -r '
				"RDAP " + ([.events[] | select(.eventAction=="expiration") | .eventDate][0] // "none")'
			return
		fi
		[ "$attempt" = 1 ] && sleep 1
	done
	case "$d" in
	*.cn)
		timeout "$WHOIS_TIMEOUT" whois -h whois.cnnic.cn "$d" 2>/dev/null |
			sed -n 's/^[Ee]xpiration Time:[[:space:]]*/WHOIS /p' |
			head -1 | grep . || echo "unknown"
		;;
	*) echo "unknown" ;;
	esac
}

# Days between now and an ISO date, so the warning window is visible at once.
days_until() {
	case "$1" in
	"" | "none" | "unknown") echo "?"; return ;;
	esac
	python3 - "$1" <<-'PY' 2>/dev/null || echo "?"
		import sys, datetime
		raw = sys.argv[1].strip().replace("/", "-")[:10]
		d = datetime.date(*map(int, raw.split("-")))
		print((d - datetime.date.today()).days)
	PY
}

probe() {
	local d=$1 addrs addr tls exp days
	# IPv4 first, then IPv6: a host that publishes only AAAA still answers TLS.
	addrs=$(dig +short +time=3 +tries=1 A "$d" @"$RESOLVER" 2>/dev/null)
	addrs="$addrs $(dig +short +time=3 +tries=1 AAAA "$d" @"$RESOLVER" 2>/dev/null)"
	tls="no"
	for addr in $addrs; do
		addr=${addr#[}
		addr=${addr%]}
		if timeout 4 bash -c "cat < /dev/null > /dev/tcp/$addr/443" 2>/dev/null; then
			tls="yes"
			break
		fi
	done
	exp=$(expiry_of "$d")
	days=$(days_until "${exp#* }")
	printf '%-22s 443=%-3s expires=%-30s days=%s\n' "$d" "$tls" "$exp" "$days"
}

export -f expiry_of days_until probe
export RESOLVER WHOIS_TIMEOUT
printf '%s\n' "$@" | xargs -r -P 4 -I{} bash -c 'probe "$@"' _ {}
