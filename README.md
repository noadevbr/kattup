# Sibe Installer
<p align="center">   <img src="https://sibe-lang.pages.dev/logo.svg" href="https://sibe-lang.pages.dev/" width="100" alt="Sibe logo"> </p>

<p align="center">   Installer for <a href="https://github.com/sibe-lang/sibe">Sibe</a> and <a href="https://github.com/sibe-lang/whisker-ls">Whisker-LS</a>. </p>

---

## Installation

Run the following command:

```bash
curl -fsSL https://raw.githubusercontent.com/noadevbr/kattup/refs/heads/main/installer.sh | bash
```

The installer downloads the binaries from GitHub Releases and places them in `~/.local/bin`.

## Supported platforms

| Platform | Architecture |
| -------- | ------------ |
| Linux    | x86_64       |
| Linux    | aarch64      |
| Linux    | x86          |
| macOS    | x86_64       |
| macOS    | aarch64      |

## Requirements

- `curl`
- `sha256sum` or `shasum`
- `bash`

The installer also uses standard system utilities such as `uname`, `install`, and `awk`.

## After installation

Make sure `~/.local/bin` is in your `PATH`.

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Check the installation:

```bash
sibe --help
```

If you installed Whisker-LS:

```bash
whisker-ls
```
## License

See [LICENSE](LICENSE) for details.
