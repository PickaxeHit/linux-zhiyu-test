#!/bin/bash
# XBPS's Dewey comparator stores each numeric component and revision in int.
# Encode the common YYYYMMDD.(run_id*1000+attempt) release without overflow.
# Split the full run ID at 10^9; use the attempt as the integer revision.
xbps_version() {
    local version revision date run_attempt run_id attempt
    version=$(printf '%s' "${1:?upstream version}" | tr -- '-+' '.p')
    revision=${PKG_REVISION:-1}
    if [[ $revision =~ ^([0-9]{8})\.([0-9]{1,18})$ ]]; then
        date=${BASH_REMATCH[1]}
        run_attempt=$((10#${BASH_REMATCH[2]}))
        run_id=$((run_attempt / 1000))
        attempt=$((run_attempt % 1000))
        if ((run_id < 1 || run_id / 1000000000 > 2147483647 || attempt < 1)); then
            echo 'Invalid CI revision for XBPS' >&2
            return 1
        fi
        printf '%s.%s.%d.%09d_%d\n' "$version" "$date" "$((run_id / 1000000000))" "$((run_id % 1000000000))" "$attempt"
    else
        revision=${XBPS_REVISION:-$revision}
        if ! [[ $revision =~ ^[1-9][0-9]{0,9}$ ]] || ((10#$revision > 2147483647)); then
            echo 'XBPS local revision must be a positive signed 32-bit integer' >&2
            return 1
        fi
        printf '%s_%s\n' "$version" "$revision"
    fi
}
