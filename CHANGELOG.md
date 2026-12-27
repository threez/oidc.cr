# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.9] - 2026-12-27

### Fixed

- `user_info` sent the request, including the bearer token, to the host of the
  token endpoint even if the provider has its `userinfo_endpoint` on another host
  (Google does), and never closed the connection.

## [0.1.6] - 2026-10-11

### Changed

- Bumped the `ameba` dev dependency to `~> 1.7.0`.
- Standardized the CI workflow into separate `lint` and `test` jobs, updated
  `actions/checkout` to `v4`, and added shards caching and a compile check.

## [0.1.5]

- See git history for changes prior to this changelog.
