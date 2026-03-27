// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {VegaVotingToken} from "../src/VegaVotingToken.sol";
import {StakingVV} from "../src/StakingVV.sol";
import {ResultVotingToken} from "../src/ResultVotingToken.sol";
import {VotingGovernor} from "../src/VotingGovernor.sol";

contract VotingTest is Test {
    VegaVotingToken vv;
    StakingVV staking;
    ResultVotingToken resultToken;
    VotingGovernor gov;

    address admin = address(this);
    address alice = address(0xA1);
    address bob = address(0xB0);

    uint256 STAKE_AMOUNT = 1000e18;

    function setUp() public {
        vv = new VegaVotingToken();
        staking = new StakingVV(address(vv));
        resultToken = new ResultVotingToken();
        gov = new VotingGovernor(address(staking), address(resultToken));
        resultToken.setGovernor(address(gov));

        vv.mint(alice, STAKE_AMOUNT);
        vv.mint(bob, STAKE_AMOUNT);
    }

    function test_stake_transfersTokens() public {
        vm.startPrank(alice);
        vv.approve(address(staking), STAKE_AMOUNT);
        staking.stake(STAKE_AMOUNT, 1, 1);
        vm.stopPrank();

        assertEq(vv.balanceOf(address(staking)), STAKE_AMOUNT);
        assertEq(vv.balanceOf(alice), 0);
    }

    function test_stake_invalidDuration_reverts() public {
        vm.startPrank(alice);
        vv.approve(address(staking), STAKE_AMOUNT);
        vm.expectRevert();
        staking.stake(STAKE_AMOUNT, 5, 1);
        vm.stopPrank();
    }

    function test_unstake_beforeExpiry_doesNotReturn() public {
        vm.startPrank(alice);
        vv.approve(address(staking), STAKE_AMOUNT);
        staking.stake(STAKE_AMOUNT, 2, 1);
        staking.unstake();
        vm.stopPrank();

        assertEq(vv.balanceOf(alice), 0);
    }

    function test_unstake_afterExpiry_returnsTokens() public {
        vm.startPrank(alice);
        vv.approve(address(staking), STAKE_AMOUNT);
        staking.stake(STAKE_AMOUNT, 1, 1);
        vm.stopPrank();

        vm.warp(block.timestamp + 366 days);

        vm.prank(alice);
        staking.unstake();

        assertEq(vv.balanceOf(alice), STAKE_AMOUNT);
    }

    function test_getVotingPower_decreasesOverTime() public {
        vm.startPrank(alice);
        vv.approve(address(staking), STAKE_AMOUNT);
        staking.stake(STAKE_AMOUNT, 1, 1);
        vm.stopPrank();

        uint256 powerNow = staking.getVotingPower(alice);
        vm.warp(block.timestamp + 100 days);
        uint256 powerLater = staking.getVotingPower(alice);

        assertGt(powerNow, powerLater);
    }

    function test_getVotingPower_zeroAfterExpiry() public {
        vm.startPrank(alice);
        vv.approve(address(staking), STAKE_AMOUNT);
        staking.stake(STAKE_AMOUNT, 1, 1);
        vm.stopPrank();

        vm.warp(block.timestamp + 366 days);
        assertEq(staking.getVotingPower(alice), 0);
    }

    function _createProposal() internal returns (uint256) {
        address[] memory targets = new address[](1);
        targets[0] = address(0);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);

        return gov.proposeWithCustomSettings(
            targets, values, calldatas,
            "Test proposal", 1e30, 7 days
        );
    }

    function test_propose_onlyOwner() public {
        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);

        vm.prank(alice);
        vm.expectRevert();
        gov.proposeWithCustomSettings(targets, values, calldatas, "desc", 100, 7 days);
    }

    function test_oldPropose_reverts() public {
        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);

        vm.expectRevert();
        gov.propose(targets, values, calldatas, "desc");
    }
    
    function test_finalize_mintsNFT() public {
        vm.startPrank(alice);
        vv.approve(address(staking), STAKE_AMOUNT);
        staking.stake(STAKE_AMOUNT, 1, 1);
        vm.stopPrank();

        uint256 proposalId = _createProposal();
        vm.warp(block.timestamp + 8 days);
        gov.finalize(proposalId);

        assertEq(resultToken.ownerOf(0), admin);
    }

    function test_finalize_twice_reverts() public {
        vm.startPrank(alice);
        vv.approve(address(staking), STAKE_AMOUNT);
        staking.stake(STAKE_AMOUNT, 1, 1);
        vm.stopPrank();

        uint256 proposalId = _createProposal();
        vm.warp(block.timestamp + 8 days);
        gov.finalize(proposalId);

        vm.expectRevert("already finalized");
        gov.finalize(proposalId);
    }

    function test_mint_onlyGovernor() public {
        vm.prank(alice);
        vm.expectRevert();
        resultToken.mint(alice, 1, 100, 50, 200, block.timestamp, block.timestamp + 1 days, "desc");
    }

    function test_tokenURI_notEmpty() public {
        vm.startPrank(alice);
        vv.approve(address(staking), STAKE_AMOUNT);
        staking.stake(STAKE_AMOUNT, 1, 1);
        vm.stopPrank();

        uint256 proposalId = _createProposal();
        vm.warp(block.timestamp + 8 days);
        gov.finalize(proposalId);

        string memory uri = resultToken.tokenURI(0);
        assertGt(bytes(uri).length, 0);
    }
}