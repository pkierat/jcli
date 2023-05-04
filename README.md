# JCLI

JCLI is a wrapper script for Jenkins CLI.

## Features

* Simple configuration
* Automatic download of jenkins-cli.jar
* Completion (currently only for ZSH)
* Job and group names cache (as an environment variable)

## Installation

1. Put the script in a directory that is included in `$PATH`
1. Make the script executable (if necessary):
   ```
   $ chmod 755 `which jcli`
   ```
1. Run the script to configure it:
   ```
   $ jcli
   ```

## Completion

## ZSH

Add the following line to your `${HOME}/.zshrc`:

```
source <(jcli completion zsh)
```

## BASH and other shells

Currently not supported. Feel free to post a PR :-)

