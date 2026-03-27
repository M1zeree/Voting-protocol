// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Governor} from "@openzeppelin/contracts/governance/Governor.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {GovernorStorage} from "@openzeppelin/contracts/governance/extensions/GovernorStorage.sol";
import {GovernorCountingSimple} from "@openzeppelin/contracts/governance/extensions/GovernorCountingSimple.sol";

import {StakingVV} from "./StakingVV.sol";
import {ResultVotingToken} from "./ResultVotingToken.sol";

contract VotingGovernor is Governor, GovernorCountingSimple, GovernorStorage, Ownable {
    StakingVV public stakeVV;
    ResultVotingToken public resultNFT;

    mapping(uint256 => uint256) public finalizationThresholds;
    mapping(uint256 => string) public descriptions;
    mapping(uint256 => uint256) public votingPeriods;

    mapping(uint256 => bool) public finalized; 

    constructor(address _stakeVV, address _resultNFT)
        Governor("VotingGovernor")
        Ownable(msg.sender)
    {
        stakeVV = StakingVV(_stakeVV);
        resultNFT = ResultVotingToken(_resultNFT);
    }

    function _getVotes(address account, uint256, bytes memory)
        internal
        view
        override
        returns (uint256)
    {
        return stakeVV.getVotingPower(account);
    }

    function state(uint256 proposalId) public view override returns (ProposalState) {
        ProposalState baseState = super.state(proposalId);

        if (baseState != ProposalState.Active) {
            return baseState;
        }

        (uint256 forVotes, uint256 againstVotes,) = proposalVotes(proposalId);
        uint256 threshold = finalizationThresholds[proposalId];

        if (forVotes >= threshold) {
            return ProposalState.Succeeded;
        }

        if (againstVotes >= threshold) {
            return ProposalState.Defeated;
        }

        return baseState;
    }

    function propose(
        address[] memory,
        uint256[] memory,
        bytes[] memory,
        string memory
    ) public pure override returns (uint256) {
        revert("use proposeWithCustomSettings");
    }

    function proposeWithCustomSettings(
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        string memory description,
        uint256 finalizationThreshold,
        uint256 votingPeriod_
    ) public onlyOwner returns (uint256) {
        require(votingPeriod_ > 0, "voting period = 0");

        uint256 proposalId = super.propose(targets, values, calldatas, description);

        finalizationThresholds[proposalId] = finalizationThreshold;
        descriptions[proposalId] = description;
        votingPeriods[proposalId] = votingPeriod_;

        return proposalId;
    }

    function proposalDeadline(uint256 proposalId)
        public
        view
        override(Governor)
        returns (uint256)
    {
        uint256 snapshot = proposalSnapshot(proposalId);
        return snapshot + votingPeriods[proposalId];
    }

    function finalize(uint256 proposalId) external {
        require(!finalized[proposalId], "already finalized");

        ProposalState st = state(proposalId);

        require(
            st == ProposalState.Succeeded || st == ProposalState.Defeated,
            "not finished"
        );

        finalized[proposalId] = true;

        (uint256 forVotes, uint256 againstVotes,) = proposalVotes(proposalId);

        resultNFT.mint(
            msg.sender,
            proposalId,
            forVotes,
            againstVotes,
            finalizationThresholds[proposalId],
            proposalSnapshot(proposalId),
            proposalDeadline(proposalId),
            descriptions[proposalId]
        );
    }
    function _propose(
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        string memory description,
        address proposer
    )
        internal
        override(Governor, GovernorStorage)
        returns (uint256)
    {
        return super._propose(targets, values, calldatas, description, proposer);
    }


    function votingDelay() public pure override returns (uint256) {
        return 1;
    }

    function votingPeriod() public pure override returns (uint256) {
        return 1; 
    }

    function quorum(uint256) public pure override returns (uint256) {
        return 0;
    }

    function clock() public view override returns (uint48) {
        return uint48(block.timestamp);
    }

    function CLOCK_MODE() public view override returns (string memory) {
        return "mode=timestamp";
    }
}