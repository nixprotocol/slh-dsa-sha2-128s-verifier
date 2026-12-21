# Contributing

Thanks for considering a contribution. This repository is a single-purpose,
standalone verifier; keep changes small and focused.

## Development

Requires [Foundry](https://book.getfoundry.sh/).

```bash
forge build
forge test -vv
```

- Do not commit private keys, RPC credentials, `.env` files, or other secrets.
- Do not copy AGPL-licensed code or NixWallet wallet/UI code into this
  repository.
- Do not change the verifier's semantics, constants, or API silently. Any
  change to `src/SLHDSA_SHA2_128s_Verifier.sol` or its interface is a new
  version: update the version constants, test vectors, and tests, and coordinate
  syncing the change with the NixWallet source.
- Add or update tests for behavior changes. Test vectors are public oracle
  material only (no secret keys).

## Security issues

Do not open a public issue for a suspected vulnerability. Follow
[`SECURITY.md`](SECURITY.md) instead.

## License

By contributing, you agree that your contributions are licensed under the
repository's MIT license (see [`LICENSE`](LICENSE)).
