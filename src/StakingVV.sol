// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {VegaVotingToken} from "./VegaVotingToken.sol";

struct Stake{
    uint256 amount;
    uint256 M;
    uint256 N;
    uint256 start;
}

contract StakingVV {
    VegaVotingToken tokenVV;
    mapping (address => Stake[]) stakes;

    constructor(address _token){
        tokenVV = VegaVotingToken(_token);
    }

    function stake(uint256 amount,uint256 M,uint256 N) external { //stake on M/N hours
        require(N>0);
        require(M>=N);
        require(M<1_000_000); // чтобы дальше при возврате застейканных токенов транзакция не отменилась из-за переполнения
        require(N<1_000_000);
        require(M<=4*N);

        bool ok = tokenVV.transferFrom(msg.sender,address(this),amount);
        if (ok) {
            stakes[msg.sender].push(Stake(amount,M,N,block.timestamp));
        } else {
            revert("transfer failed");
        }
    }

    function unstake() external {
        for (uint256 i = stakes[msg.sender].length; i > 0; i--) {
            Stake memory tmp = stakes[msg.sender][i - 1];
            uint256 expiry = tmp.start + (tmp.M * 86400) / tmp.N;
            
            if (block.timestamp >= expiry) {
                stakes[msg.sender][i - 1] = stakes[msg.sender][stakes[msg.sender].length - 1];
                stakes[msg.sender].pop();
                tokenVV.transfer(msg.sender, tmp.amount);
            }
        }
    }

    function getVotingPower(address account) public view returns (uint256)
    {
        uint256 res=0;
        for (uint256 i=0;i<stakes[account].length;i++)
        {
            Stake memory tmp = stakes[account][i];

            uint256 expiry = tmp.start + (tmp.M * 86400) / tmp.N;
            if (block.timestamp >= expiry) continue;

            uint256 remaining = expiry - block.timestamp;
            res += remaining * remaining * tmp.amount;
        }
        return res;
    }
}