<div align="center">

# hadolint

**A Dockerfile linter that also checks the shell in RUN instructions.**

![GitHub Release](https://img.shields.io/github/v/release/hadolint/hadolint?display_name=tag)
![GitHub License](https://img.shields.io/github/license/hadolint/hadolint)

</div>

## About

hadolint parses a Dockerfile and checks it against best-practice rules (`DL`
codes): pinned base image tags and package versions, `WORKDIR` instead of
`cd`, `apt-get install -y --no-install-recommends`, `COPY` over `ADD`, and
more. The shell in each `RUN` instruction is checked with ShellCheck (`SC`
codes), which is compiled into hadolint: no `shellcheck` executable is needed.

- `hadolint Dockerfile`: lint a file (`hadolint - < Dockerfile` reads stdin)
- `hadolint --ignore DL3008 Dockerfile`: skip a rule
- `hadolint --format json Dockerfile`: also checkstyle, codeclimate,
  gitlab_codeclimate, gnu, codacy, sarif, sonarqube, junit
- `hadolint --failure-threshold warning Dockerfile`: choose what fails CI

Configuration is read from `.hadolint.yaml` in the current directory, then
`$XDG_CONFIG_HOME/hadolint.yaml` (`~/.config/hadolint.yaml`), or the file given
with `--config`. Inline: `# hadolint ignore=DL3008,SC2086` above an instruction.

Bash, zsh and fish completions are included. ThirdPartyNotices.txt lists the
licences of the libraries compiled into the binary.

**[Read the documentation](https://github.com/hadolint/hadolint#readme)**
