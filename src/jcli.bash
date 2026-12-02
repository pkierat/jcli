#!/usr/bin/env bash

shopt -s patsub_replacement

: ${JCLI_DATA:=${HOME}/.jenkins-cli}
: ${JCLI_CONFIG:=${JCLI_DATA}/config${JCLI_PROFILE:+-${JCLI_PROFILE}}}
: ${JCLI_AUTH:=${JCLI_DATA}/auth${JCLI_PROFILE:+-${JCLI_PROFILE}}}

__jcli_subcmds() {
    local subcmds=(build console help list-jobs version who-am-i)
    COMPREPLY=($(compgen -W "${subcmds[*]}" -- "$1"))
}

__jcli_build() {
    if [[ ${COMP_CWORD} -eq 2 ]]; then
        __jcli_jobs "$@"
    elif [[ ${COMP_WORDS[-2]} = '-p' ]]; then
        local params job=${COMP_WORDS[2]}
        params=($(__jcli_job_params "${job}"))
        COMPREPLY=($(compgen -W "${params[*]/*/&=}" "$1"))
    else
        COMPREPLY=($(compgen -W "-c -f -p -s -v -w" "$1"))
    fi
}

__jcli_console() {
    if [[ ${COMP_CWORD} -eq 2 ]]; then
        __jcli_jobs "$@"
    else
        COMPREPLY=($(compgen -W "-f -n" "$1"))
    fi
}

__jcli_list_jobs() {
    [[ ${COMP_CWORD} -eq 2 ]] && __jcli_jobs "$@"
}

__jcli_jobs() {
    local dir subjobs prefix="${1}"

    if which fzf > /dev/null; then
        match=$(cd "${JCLI_DATA}/cache/" && find . -type d | grep -v '^\.$' | sed 's|^./||' | fzf --cycle -1 -0 -q "${prefix}")
        if [[ $? = 130 || -n "${match}" ]]; then
            COMPREPLY=("${match/ /\\ }")
            return 0
        fi
    fi

    [[ ${prefix} = */* ]] && { dir=${prefix%/*}; base="${prefix##*/}"; }

    if [[ -d "${JCLI_DATA}/cache/${dir}" ]]; then
        readarray -t subjobs < <(ls -1 "${JCLI_DATA}/cache/${dir}" 2>/dev/null)
    fi

    if [[ -z ${subjobs[0]} ]]; then
        readarray -t subjobs < <(jcli list-jobs ${dir:+"${dir}"} 2>/dev/null)
        if [[ ${#subjobs[@]} -gt 0 && -n ${subjobs[0]} ]]; then
            mkdir -p "${JCLI_DATA}/cache/${dir}"
            (cd "${JCLI_DATA}/cache/${dir}"; mkdir "${subjobs[@]}")
        fi
    fi

    local -a paths
    for subjob in "${subjobs[@]}"; do
        paths+=("${dir:+${dir}/}${subjob}/")
    done

    local -a candidates
    compopt -o nospace
    readarray -t candidates < <(IFS='|' compgen -W "$(IFS='|'; echo "${paths[*]}")" "${prefix}")
    readarray -t COMPREPLY < <(printf '%q\n' "${candidates[@]//\/\//\/}")
}

__jcli_job_params() {
    local job="/$(sed -e 's|\\||g' -e 's|//|/|g' -e 's|/*$||' <<< "${1}")"
    local params="${JCLI_DATA}/cache/${job}/.params"
    if [[ ! -f "${params}" ]]; then
        (
            source "${JCLI_CONFIG}" || return 1
            local url="${JENKINS_URL}/${job//\///job/}/api/json"
            curl -s -K <(printf 'user = "%s"\n' "$(<"${JCLI_AUTH}")") "${url// /%20}" \
                | jq -r '.property[]? | .parameterDefinitions[]? | .name' \
                > "${params}"
        )
    fi
    echo "$(<"${params}")"
}

__jcli_subcmd_args() {
    case "${COMP_WORDS[1]}" in
    build)
        __jcli_build "$@"
        ;;
    list-jobs)
        __jcli_list_jobs "$@"
        ;;
    console)
        __jcli_console "$@"
        ;;
    help)
        __jcli_subcmds "$@"
        ;;
    esac
}

_jcli() {
    shift
    if [[ ${COMP_CWORD} -ge 2 ]]; then
        __jcli_subcmd_args "$@"
    else
        __jcli_subcmds "$@"
    fi
}

complete -F _jcli jcli
