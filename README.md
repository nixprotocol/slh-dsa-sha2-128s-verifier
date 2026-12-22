# SLH-DSA-SHA2-128s EVM verifier

A small, self-contained Solidity verifier for **final FIPS 205 SLH-DSA-SHA2-128s**
(pure mode, empty context), verified on-chain with the SHA-256 precompile at
`0x02`.

> **Status: experimental and unaudited.** This repository has not completed an
> external security audit. Do not treat it as production-ready infrastructure or
> deploy it with real funds until it has been independently reviewed. See
> `SECURITY.md`.

## What this is

`src/SLHDSA_SHA2_128s_Verifier.sol` is a standalone, immutable verifier:

- **Scheme:** final FIPS 205 SLH-DSA-SHA2-128s
  - `n = 16`, `h = 63`, `d = 7`, `h' = 9`, `a = 12`, `k = 14`, `w = 16`, `m = 30`
- **Mode:** pure SLH-DSA with empty context; the 32-byte `digest` argument is
  FIPS 205 message `M` (the contract wraps `M' = 0x00 || 0x00 || M` internally)
- **Public key:** 32 bytes packed as `PK.seed || PK.root`
- **Signature:** exactly 7,856 bytes
- **Dependencies:** SHA-256 precompile at address `0x02`; no imports, no external
  libraries
- **State:** none; all values are constants
- **Privileges:** no owner, no proxy, no delegatecall, no selfdestruct
- **Failure behavior:** returns `false` for a wrong-length signature; reverts
  only on an EVM/precompile failure (missing precompile, failed staticcall, or
  non-32-byte return)

The source is SPDX MIT-licensed. The contract is self-contained and should be
deployed directly (no constructor arguments).

## API

```solidity
interface ISLHDSA128sVerifier {
    function verify(bytes32 publicKey, bytes32 digest, bytes calldata signature)
        external
        view
        returns (bool valid);

    function schemeVersionId() external view returns (bytes32);
    function version() external view returns (bytes32);
}
```

Constants:

- `SCHEME_VERSION_ID` / `schemeVersionId()` = `bytes32("slh-dsa-sha2-128s")`
- `VERIFIER_VERSION` / `version()` = `bytes32("v1.0.0")`
- `SIGNATURE_LENGTH` = `7856`

### Usage

Copy `src/interfaces/ISLHDSA128sVerifier.sol` into your project (adjust the
import path to your layout) and call `verify` on a deployed verifier address:

```solidity
import {ISLHDSA128sVerifier} from "./ISLHDSA128sVerifier.sol";

contract Example {
    ISLHDSA128sVerifier internal constant VERIFIER =
        ISLHDSA128sVerifier(0x0000000000000000000000000000000000000000); // deployed address

    function isValid(bytes32 publicKey, bytes32 digest, bytes calldata signature)
        external
        view
        returns (bool)
    {
        return VERIFIER.verify(publicKey, digest, signature);
    }
}
```

`publicKey` is `PK.seed || PK.root`; `digest` is the 32-byte FIPS 205 message
`M`; `signature` must be exactly 7,856 bytes. Wrong-length signatures return
`false`; malformed or failed SHA-256 precompile calls revert. Replace the zero
address with the deployed verifier address and, if your integration requires a
pinned deployment, check `schemeVersionId()` and `version()` as well.

### Scope limits

This contract deliberately does **not** implement:

- other FIPS 205 parameter sets or SLH-DSA-SHAKE variants;
- the pre-hash variants (`HashSLH-DSA`);
- caller-supplied context strings;
- arbitrary-length message verification (callers pass a 32-byte digest);
- the legacy 128-24 beta parameter set.

Adding those requires a separate versioned contract or a different API; do not
treat this contract as a general-purpose SLH-DSA library.

## Build and test

Requires [Foundry](https://book.getfoundry.sh/) (`forge`). The test suite is
self-contained and does not need external Solidity dependencies.

```bash
forge build
forge test -vv
```

The tests check:

- scheme/version views and EIP-170/EIP-3860 size bounds;
- 21 valid/invalid oracle vectors (valid OpenSSL/noble vectors plus mutated
  signatures, wrong lengths, edge case public keys/digests);
- malformed precompile responses (31-byte, 33-byte, empty, reverting) revert
  instead of being treated as valid;
- wrong-length signatures return `false`.

Vectors live in `test-vectors/slh-dsa-128s-verifier-vectors.txt`. They are
test-only public vectors generated from OpenSSL and `@noble/post-quantum`
(oracles, not runtime dependencies) and include valid and negative cases.
No secret keys are included.

## Deployment

Deployment is intentionally manual; this repository contains no network defaults,
private keys, or release ceremony logic. The contract has no constructor arguments.

A minimal deployment script is included for dry-run simulation and reproducible
broadcast via Foundry:

```bash
# 1. Simulate only (no transaction is sent). Inspect the result.
forge script script/DeployVerifier.s.sol:DeployVerifier --rpc-url "$RPC_URL"

# 2. Broadcast using your Foundry signing configuration (hardware wallet/account
#    or explicit private key). Never commit keys or .env files.
forge script script/DeployVerifier.s.sol:DeployVerifier \
  --rpc-url "$RPC_URL" --broadcast --account <account>
```

Alternatively deploy the single file directly:

```bash
forge create src/SLHDSA_SHA2_128s_Verifier.sol:SLHDSA_SHA2_128s_Verifier \
  --rpc-url "$RPC_URL" --broadcast --account <account>
```

Use a throwaway/test account first and verify the deployment before pointing any
wallet or integration at it. After deployment, record:

- chain id, deployed address, transaction hash, and deployer;
- exact commit, solc version (0.8.28), via-IR/optimizer settings, and runtime
  bytecode hash (`keccak256(eth_getCode(address))`);
- `schemeVersionId()` and `version()` return values;
- confirmation that the deployed runtime code matches the reviewed artifact.

The script is convenience tooling only; the verifier's trust properties do not
depend on the deployment method. For deterministic same-address deployments,
use your own CREATE2 factory/salt ceremony rather than assuming this script
produces a cross-chain address.

## Measured cost

On the reference EVM setup (Foundry/solc 0.8.28, via-IR, optimizer 200 runs), a
valid SLH-DSA-SHA2-128s verification measured approximately **1,050,000 gas**
using ~2,087 SHA-256 precompile calls for one valid vector (NixWallet reference
benchmark). `testValidVectorGasSnapshot` in this repository measures the same
path locally (observed ~1,077,000 gas for the first vector) and enforces a
900,000–1,200,000 gas band to catch drift. Verification cost is
input-dependent because WOTS+ chain lengths depend on the signed node and
checksum digits: a valid verification performs a theoretical 570–3,825 SHA-256
precompile calls (H_msg/MGF1: 2; FORS leaf/auth nodes and roots compression:
183; WOTS-PK compressions and XMSS parent hashes: 70; WOTS+ chains: 315–3,570),
depending on signature contents. Gas also varies with EVM implementation,
caller overhead, and memory expansion; measure on your target chain before
relying on a number.

## Security notes and limitations

- **Unaudited:** no external audit has been completed. Treat any deployment as
  experimental.
- **Precompile dependency:** verification assumes the standard SHA-256
  precompile at `0x02`. A chain without it, or a chain whose precompile returns
  unexpected data, is not supported; malformed return data causes a revert.
- **Assembly implementation:** the verifier uses hand-written EVM assembly and
  is not marked memory-safe internally. The external surface is a single
  `view` function with no persistent state.
- **Pure mode only:** the contract expects the 32-byte digest produced by the
  caller and applies the FIPS 205 pure/empty-context domain prefix. It does not
  hash arbitrary messages or contexts itself.
- **Key encoding:** public keys are packed as `PK.seed || PK.root`; splitting
  the two 16-byte halves into separate `bytes32` values with left-aligned
  padding is a caller-side convention, not part of this verifier.
- **Zero-key policy:** the verifier performs cryptographic verification only
  and does not reject an all-zero public key. Any nonzero-key or key-registration
  policy belongs to the caller (as in NixWallet's wallet/factory).

## Provenance

This verifier was implemented in-house for the NixWallet project and extracted
into this standalone repository. The implementation was checked against
independent FIPS 205 implementations (OpenSSL and `@noble/post-quantum`) as test
oracles, including byte-exact signature comparisons and valid/invalid vector
checks. Those libraries are not runtime dependencies of the Solidity contract.

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md). Please report security issues
privately per [`SECURITY.md`](SECURITY.md), and do not change the verifier's
semantics, constants, or API without coordinating a new version.

## License

MIT. See `LICENSE`.
