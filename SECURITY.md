# Security

This verifier is **experimental and unaudited**. It has not completed an
external security review. Do not deploy it with real user funds or treat it as
production infrastructure without an independent audit.

## Reporting a vulnerability

Please do not open a public issue for a suspected vulnerability. Report it
privately through GitHub's **Private vulnerability reporting** on this
repository (Security tab → "Report a vulnerability") and include:

- affected commit/version and bytecode hash;
- a minimal reproduction or failing vector;
- impact assessment and any suggested fix.

## Scope

The verifier is a pure, stateless contract using the SHA-256 precompile at
`0x02`. It has no owner, storage, proxy, delegatecall, or upgrade path. It
supports only final FIPS 205 SLH-DSA-SHA2-128s, pure mode with empty context,
with a 32-byte digest and 32-byte packed public key (`PK.seed || PK.root`).
