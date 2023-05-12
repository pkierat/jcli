# JCLI

JCLI is a wrapper script for Jenkins CLI.

## Features

* Simple configuration
* Automatic download of jenkins-cli.jar
* Completion (currently only for ZSH and BASH)
* Job and group names cache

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

## BASH

Add the following line to your `${HOME}/.bashrc`:

```
source <(jcli completion bash)
```

## Cache

Job groups are cached in `${HOME}/.jenkins-cli/cache` directory as subdirectories.
Should you need to clear the cache, just remove the directory.
