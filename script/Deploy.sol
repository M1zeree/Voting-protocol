// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script} from "forge-std/Script.sol";
import {VegaVotingToken} from "../src/VegaVotingToken.sol";
import {StakingVV} from "../src/StakingVV.sol";
import {ResultVotingToken} from "../src/ResultVotingToken.sol";
import {VotingGovernor} from "../src/VotingGovernor.sol";

contract Deploy is Script {
    function run() public {
        vm.startBroadcast();

        VegaVotingToken vv = new VegaVotingToken();
        StakingVV staking = new StakingVV(address(vv));
        ResultVotingToken resultToken = new ResultVotingToken();
        VotingGovernor gov = new VotingGovernor(address(staking), address(resultToken));

        resultToken.setGovernor(address(gov));

        vm.stopBroadcast();
    }
}