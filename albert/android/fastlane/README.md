fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## Android

### android internal

```sh
[bundle exec] fastlane android internal
```

Run Compasso DevOps Firebase/Cloud preflight audit, Flutter tests, build signed AAB, and upload to Google Play Internal Testing

### android closed

```sh
[bundle exec] fastlane android closed
```

Run Compasso DevOps Firebase/Cloud preflight audit, Flutter tests, build (or take verified) signed AAB, and upload to Google Play Closed Testing (alpha)

### android upload_internal

```sh
[bundle exec] fastlane android upload_internal
```

Upload already-built app-release.aab directly to Google Play Internal Testing

### android upload_closed

```sh
[bundle exec] fastlane android upload_closed
```

Upload already-built app-release.aab directly to Google Play Closed Testing (alpha)

### android promote_closed

```sh
[bundle exec] fastlane android promote_closed
```

Promote latest Internal Testing release to Closed Testing (alpha)

### android promote_production

```sh
[bundle exec] fastlane android promote_production
```

Promote latest Internal Testing release to Production

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
