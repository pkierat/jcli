#!/bin/bash

: ${JCLI_DATA:=${HOME}/.jenkins-cli}
: ${JENKINS_JAR:=${JCLI_DATA}/jenkins-cli.jar}
: ${JCLI_CONFIG:=${JCLI_DATA}/config${JCLI_PROFILE:+-${JCLI_PROFILE}}}
: ${JCLI_AUTH:=${JCLI_DATA}/auth${JCLI_PROFILE:+-${JCLI_PROFILE}}}

prompt() {
    local input
    while [[ -z "${input}" ]]; do
        read -r ${2:+-s} -p "$1: " input
        [[ -n "$2" ]] && echo >&2
    done
    echo "${input}"
}

error() { echo "ERROR: $*" >&2; exit 1; }

is_configured() {
    [[ -f ${JCLI_CONFIG} && -f ${JCLI_AUTH} ]] && grep -q '^JENKINS_URL=' "${JCLI_CONFIG}"
}

init() {
    [[ -d ${JCLI_DATA} ]] || mkdir "${JCLI_DATA}"
    is_configured || {
        local url username token
        url="$(prompt "Jenkins URL (e.g. https://jenkins.example.com)")"
        username="$(prompt "Jenkins username")"
        token="$(prompt "Jenkins token" silent)"
        (
            umask 077
            printf 'JENKINS_URL="%s"\n' "${url}" > "${JCLI_CONFIG}" &&
            printf '%s:%s\n' "${username}" "${token}" > "${JCLI_AUTH}"
        ) || error "Initialization failed."
    }

    source "${JCLI_CONFIG}" || error "Configuration not readable."

    [[ -f ${JENKINS_JAR} ]] || {
        echo "Downloading jenkins-cli.jar..." >&2
        curl -fsSL -o "${JENKINS_JAR}" "${JENKINS_URL}/jnlpJars/jenkins-cli.jar" \
            || error "Failed to download jenkins-cli.jar."
        echo "Done." >&2
    }
}

if [[ $1 != "completion" ]]; then
    : ${JAVA_HOME:=$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}
    "${JAVA_HOME}/bin/java" -version >/dev/null 2>&1 \
        || error "Failed to run ${JAVA_HOME}/bin/java."

    init
    exec "${JAVA_HOME}/bin/java" \
        -jar "${JENKINS_JAR}" \
        -s "${JENKINS_URL}" \
        -auth "@${JCLI_AUTH}" "$@"
fi

if [[ $2 != "zsh" && $2 != "bash" ]]; then
    echo "Completion for '$2' is not supported." >&2
    exit 1
fi

is_configured || error "jcli is not configured yet. Run 'jcli' manually first."

[[ $2 == "zsh" ]] && cat << "END_OF_ZSH_COMPLETION"
### JCLI_ZSH_COMPLETION ###
END_OF_ZSH_COMPLETION

[[ $2 == "bash" ]] && cat << "END_OF_BASH_COMPLETION"
### JCLI_BASH_COMPLETION ###
END_OF_BASH_COMPLETION
