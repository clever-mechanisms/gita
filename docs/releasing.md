# Releasing Gitā

## Release checklist

1. Bump `MARKETING_VERSION` in [Config/Product.xcconfig](../Config/Product.xcconfig).
2. Tag new releases as `v<version>` (matching the GitHub Release URL in `.release.txt`).
3. Ensure `scripts/quality.sh` is green.
4. Build, sign, notarize, package, verify, and EdDSA-sign the universal archive:

```sh
GITA_SIGN_IDENTITY="Developer ID Application: … (PCZ6F8Q9DZ)" \
GITA_NOTARY_PROFILE=notary \
CONFIG=release ARCH=universal \
scripts/build.sh
```

Pass `NO_REVEAL=1` to skip Finder reveal, or `PACKAGE_ZIP=1` for an unsigned dry run.
`sign_update -p <zip>` uses the default login-keychain entry (never `--account`), verified against `SUPublicEDKey` in `scripts/check-updater.sh`.
