#!/usr/bin/env zsh

: ${JCLI_DATA:=${HOME}/.jenkins-cli}
: ${JCLI_CONFIG:=${JCLI_DATA}/config${JCLI_PROFILE:+-${JCLI_PROFILE}}}
: ${JCLI_AUTH:=${JCLI_DATA}/auth${JCLI_PROFILE:+-${JCLI_PROFILE}}}

__jcli_subcmds() {
    local subcmds=(
        'build:Builds a job, and optionally waits until its completion.'
        'console:Retrieves console output of a build.'
        'help:Lists all the available commands or a detailed description of single command.'
        'list-jobs:Lists all jobs in a specific view or item group.'
        'version:Outputs the current version.'
        'who-am-i:Reports your credential and permissions.'
    )
    _describe 'jcli' subcmds
}

__jcli_build() {
    if [[ ${CURRENT} -le 3 ]]; then
        __jcli_jobs
    elif [[ ${words[-2]} = '-p' ]]; then
        local job=${words[3]}
        local params=($(__jcli_job_params "${job}"))
        _values -s '=' 'build' "${params[@]}"
    else
        local opts=(
            "-c:Check for SCM changes before starting the build, and if there's no change, exit without doing a build (default: false)"
            "-f:Follow the build progress. Like -s only interrupts are not passed through to the build. (default: false)"
            "-p:Specify the build parameters in the key=value format. (default: {})"
            "-s:Wait until the completion/abortion of the command. Interrupts are passed through to the build. (default: false)"
            "-v:Prints out the console output of the build. Use with -s (default: false)"
            "-w:Wait until the start of the command (default: false)"
            )
        _describe 'build' opts
    fi
}

__jcli_console() {
    if [[ ${CURRENT} -eq 3 ]]; then
        __jcli_jobs
    else
        local opts=(
            "-f:If the build is in progress, stay around and append console output as it comes, like 'tail -f' (default: false)"
            "-n:Display the last N lines (default: -1)"
        )
        _describe 'console' opts
    fi
}

__jcli_list_jobs() {
    [[ ${CURRENT} -eq 3 ]] && __jcli_jobs
}

__jcli_jobs() {
    local dir match subjobs

    if which fzf > /dev/null; then
        match=$(cd "${JCLI_DATA}/cache/" && find . -type d | grep -v '^\.$' | sed 's|^./||' | fzf --cycle -1 -0 -q "${PREFIX}")
        if [[ $? = 130 || -n "${match}" ]]; then
            _values -s '/' '' "${match}"
            return 0
        fi
    fi

    [[ ${PREFIX} = */* ]] && { dir=${PREFIX%/*}; base=${PREFIX##*/}; }

    if [[ -d "${JCLI_DATA}/cache/${dir}" ]]; then
            subjobs=("${(f)$(ls -1 "${JCLI_DATA}/cache/${dir}/${base}*" 2>/dev/null)}")
    fi

    if [[ -z ${subjobs[1]} ]]; then
        subjobs=("${(f)$(jcli list-jobs ${dir} 2>/dev/null)}")
        if [[ ${#subjobs[@]} -gt 0 && -n ${subjobs[1]} ]]; then
            mkdir -p "${JCLI_DATA}/cache/${dir}/${^subjobs[@]}"
        fi
    fi

    local paths=("${dir:+${dir}/}${^subjobs[@]}/")
    _multi_parts -q / paths
}

__jcli_job_params() {
    local job="/${${${1//\\}//\/\//\/}%/}"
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
    case "${words[2]}" in
    build)
        __jcli_build
        ;;
    list-jobs)
        __jcli_list_jobs
        ;;
    console)
        __jcli_console
        ;;
    help)
        __jcli_subcmds
        ;;
    esac
}

_jcli() {
    _arguments "1:subcommand:__jcli_subcmds" ":subcommand args:->args"
    __jcli_subcmd_args
}

compdef _jcli jcli

set +x
