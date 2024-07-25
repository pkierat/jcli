#!/bin/bash

: ${JCLI_DATA:=${HOME}/.jenkins-cli}
: ${JENKINS_JAR:=${JCLI_DATA}/jenkins-cli.jar}
: ${JCLI_CONFIG:=${JCLI_DATA}/config${JCLI_PROFILE:+-${JCLI_PROFILE}}}

prompt() {
    local input
    while [[ -z "${input}" ]]; do
        read -p "$1: " input
    done
    echo ${input}
}

error() { echo "ERROR: $*" >&2; exit 1; }

is_configured() {
    [[ -f ${JCLI_CONFIG} && $(grep -c JENKINS ${JCLI_CONFIG}) -eq 3 ]]
}

init() {
    [[ -d ${JCLI_DATA} ]] || mkdir "${JCLI_DATA}"
    is_configured || {
        cat > ${JCLI_CONFIG} <<-JCLI_CONFIG
		JENKINS_URL="$(prompt "Jenkins URL (e.g. https://jenkins.example.com)")"
		JENKINS_USERNAME="$(prompt "Jenkins username")"
		JENKINS_PASSWORD="$(prompt "Jenkins token")"
		JCLI_CONFIG
        [[ $? -eq 0 ]] && chmod 600 ${JCLI_CONFIG} || error "Initialization failed."
    }

    source "${JCLI_CONFIG}" || error "Configuration not readable."

    [[ $? -eq 0 && -f ${JCLI_DATA}/jenkins-cli.jar ]] || {
        echo "Downloading jenkins-cli.jar..." >&2
        curl "${JENKINS_URL}/jnlpJars/jenkins-cli.jar" > "${JCLI_DATA}"/jenkins-cli.jar
        echo "Done." >&2
    }
}

if [[ $1 != "completion" ]]; then
    init
    exec java \
        -jar "${JENKINS_JAR}" \
        -s "${JENKINS_URL}" \
        -auth "${JENKINS_USERNAME}:${JENKINS_PASSWORD}" "$@"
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
