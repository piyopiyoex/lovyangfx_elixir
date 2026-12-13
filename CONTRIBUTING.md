# Contributing

Thanks for helping improve LovyanGFX Elixir.

## Development

- Keep pull requests focused and describe the user-visible or maintenance impact.
- Run `just setup` and `just check` before opening a pull request. See [CI and quality checks](docs/ci.md) for prerequisites and target-specific validation.
- Update documentation and tests when behavior changes.
- Follow the repository's existing formatting and commit conventions.

## Licensing and copyright

This project follows the [REUSE Specification](https://reuse.software/).

The default licensing policy is:

- First-party source code, tests, examples, and build logic: Apache-2.0.
- Standalone documentation and project-created visual material: CC-BY-4.0.
- Trivial configuration and generated dependency metadata: CC0-1.0.
- Third-party code, fonts, and assets: retain their original license and copyright notices.

First-party contributions use the collective copyright attribution `piyopiyo.ex contributors` with the consent of their copyright holders. This convention does not transfer copyright ownership. Preserve all third-party notices and any other copyright attribution that the rights holder has not authorized changing.

By submitting a contribution, you agree to license your contribution under the license assigned to the files you modify. You retain copyright in your contribution.

When adding or modifying files, keep their SPDX metadata accurate. Prefer an SPDX header in text files and use `REUSE.toml` for binary files or formats that cannot contain comments.

Validate licensing changes with:

```sh
reuse lint --plain
```
