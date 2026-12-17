# Package receipt - ironfurnaces 0.2.21

| field | value |
|---|---|
| version | `0.2.21` |
| file | `ironfurnaces.hmod` |
| bytes | 332,988 |
| sha256 | `a93bdc4744ffb8ea6a9ef18ad4ec0a72971d3643a042457b79113b0edb6f24ab` |
| source | this tree - the port tree is the source that produced the archive |
| game | 26.3 |
| horizon | `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` |
| horizon-mixins | `e59da9094f0c2fdda6c627fe9eff22dec6a906f0` |

## Verification of these exact bytes

The hosted workflow on `test/github-actions-ironfurnaces` (GitHub Actions platform, final run
**50097850811** on a Sengi managed runner, `ROUTE_DECISION backend=sengi kind=full
runner_label=sengi-basic-4-ubuntu-2404`): `cargo fmt --check` `EXIT:0`, `cargo test` **82
passed**, `cargo clippy --all-targets -- -D warnings` `EXIT:0`; the package step rebuilt the
archive and `cmp` found no difference (`BUILD1_SHA256 == BUILD2_SHA256 == PACKAGE_SHA256`,
`CHECK_EXIT=0`, `FITS_EXIT=0`); `tools/e2e.sh` printed `PASS` + `EXIT:0` and the inverted
`SELFTEST=1` leg (routed to `generator-red`) `FAIL` + `EXIT:1`. `gh-slice.sh mirror` verified the
digest above against `package-manifest.txt` and deployed it to the port root. See `notes.md`
(the 0.2.21 section) for the full ladder, the red runs and the in-game transcript.
