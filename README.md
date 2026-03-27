# Vega Voting Protocol

A decentralized voting system built on Ethereum using ERC20 staking for voting power and ERC721 NFTs as voting result certificates.

## Architecture

The system consists of 4 smart contracts:

- VegaVotingToken (VV) — ERC20 governance token. Only the admin can mint tokens.
- StakingVV — Staking contract. Users lock VV tokens for 1–4 years to gain voting power.
- VotingGovernor — Voting logic. Only admin can create proposals. Anyone can vote and finalize.
- ResultVotingToken (VVR) — ERC721 soulbound NFT minted upon vote finalization, containing the full voting results on-chain.

## Voting Power

Each stake contributes to voting power as follows:

VP(t) = Σ D_remain(t)² * A_i

where D_remain(t) = T_expiry - t (seconds remaining) and A_i is the staked amount.

Voting power decreases quadratically as the stake approaches expiry.

## How to Use

### 1. Get VV tokens

Contact the admin to mint VV tokens to your address.

### 2. Stake tokens

Approve the staking contract to spend your tokens, then stake for a duration M/N years (where M/N ∈ [1, 4]):

VegaVotingToken.approve(StakingVV_address, amount)
StakingVV.stake(amount, M, N)

Example: stake(1000e18, 3, 2) stakes 1000 VV for 1.5 years.

### 3. Vote

Once a proposal is active, cast your vote:

VotingGovernor.castVote(proposalId, support)

- support = 1 — vote For
- support = 0 — vote Against
- support = 2 — Abstain

### 4. Finalize

A vote can be finalized when:
- The deadline has passed, or
- forVotes >= finalizationThreshold (early finalization), or
- againstVotes >= finalizationThreshold

Anyone can call:

VotingGovernor.finalize(proposalId)

Upon finalization, a soulbound ERC721 NFT is minted to the caller containing the full voting results.

### 5. Unstake

After your staking period expires, recover your tokens:

StakingVV.unstake()

All expired stakes are returned in one call.

## Admin: Creating a Proposal

Only the contract owner can create proposals:

VotingGovernor.proposeWithCustomSettings(
    targets,
    values,
    calldatas,
    description,
    finalizationThreshold,
    votingPeriod_
)

## Result NFT

Each finalized vote produces a soulbound ERC721 token with on-chain metadata:

{"proposalId":"...","start":1234567890,"end":1235567890,"forVotes":"...","againstVotes":"...","threshold":"...","description":"...","result":true}

The NFT is non-transferable (soulbound) and permanently records the outcome on-chain.

## Deployment

cp .env.example .env
fill in PRIVATE_KEY and RPC_URL

forge script script/Deploy.s.sol --rpc-url $RPC_URL --private-key $PRIVATE_KEY --broadcast

## Testing

forge test

## Dependencies

- OpenZeppelin Contracts v5
- Foundry

## address
0xa326EdE5403daaA6573c197e90b81E61820e1b93 - VegaVotingToken

0xef6df7b43576BE9B82a5e0c92568d88E9ee8ACFE - StakingVV

0xF93CAaF8f4cf4f3a1cD4238E616d50Fe4ec1cfd3 - ResultVotingToken

0x595e14210e34471244830fb528f0Ef60f04f490C - VotingGovernor