INSTALL_DIR ?= ${HOME}/.local/bin

jcli: src/jcli.out src/jcli.bash src/jcli.zsh
	cp $< $@
	chmod u+x $@

.PHONY: install clean

install: jcli
	install -D -m 755 jcli "${INSTALL_DIR}/jcli"

src/jcli.bash: src/jcli.out
	sed -i \
	    -e '/### JCLI_BASH_COMPLETION ###/r $@' \
	    -e '/### JCLI_BASH_COMPLETION ###/d' \
	    $<

src/jcli.zsh: src/jcli.out
	sed -i \
	    -e '/### JCLI_ZSH_COMPLETION ###/r $@' \
	    -e '/### JCLI_ZSH_COMPLETION ###/d' \
	    $<

src/jcli.out: src/jcli.template.sh
	cp $< $@

clean:
	rm -f src/jcli.out
