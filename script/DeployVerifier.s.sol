// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {SLHDSA_SHA2_128s_Verifier} from "../src/SLHDSA_SHA2_128s_Verifier.sol";

/// @dev Minimal inline Vm interface so this script has no forge-std dependency.
interface Vm {
    function startBroadcast() external;
    function stopBroadcast() external;
}

/// @notice Minimal deployment script for the standalone verifier.
/// @dev No private keys, RPC URLs, or network defaults are embedded. Supply the
///      sender/signing configuration through Foundry CLI or environment. Run a
///      simulation first (omit --broadcast), inspect the result, then broadcast
///      explicitly with the reviewed commit and compiler settings.
contract DeployVerifier {
    address internal constant VM_ADDRESS = 0x7109709ECfa91a80626fF3989D68f67F5b1DD12D;
    Vm internal constant vm = Vm(VM_ADDRESS);

    function run() external returns (SLHDSA_SHA2_128s_Verifier deployed) {
        vm.startBroadcast();
        deployed = new SLHDSA_SHA2_128s_Verifier();
        vm.stopBroadcast();
    }
}
