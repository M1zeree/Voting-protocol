pragma solidity ^0.8.13;

import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";

contract ResultVotingToken is ERC721URIStorage, AccessControl {
    bytes32 public constant GOVERNOR_ROLE = keccak256("GOVERNOR_ROLE");
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    uint256 private nextTokenId;
    mapping(uint256 => uint256) public proposalToToken;

    constructor() ERC721("VegaVotingResult", "VVR") {
        _grantRole(ADMIN_ROLE, msg.sender);
        _setRoleAdmin(GOVERNOR_ROLE, ADMIN_ROLE);
    }

    function setGovernor(address _governor) external onlyRole(ADMIN_ROLE) {
        _grantRole(GOVERNOR_ROLE, _governor);
    }

    function mint(
        address to,
        uint256 proposalId,
        uint256 forVotes,
        uint256 againstVotes,
        uint256 finalizationThreshold,
        uint256 start,
        uint256 end,
        string memory description
    ) external onlyRole(GOVERNOR_ROLE) {
        uint256 tokenId = nextTokenId++;

        bool result = forVotes >= finalizationThreshold || forVotes > againstVotes;

        string memory uri = string.concat(
            '{"proposalId":"', Strings.toString(proposalId),
            '","start":', Strings.toString(start),
            ',"end":', Strings.toString(end),
            ',"forVotes":', Strings.toString(forVotes),
            ',"againstVotes":', Strings.toString(againstVotes),
            ',"threshold":', Strings.toString(finalizationThreshold),
            ',"description":"', description,
            '","result":', result ? 'true' : 'false',
            '}'
        );

        _mint(to, tokenId);
        _setTokenURI(tokenId, uri);
        proposalToToken[proposalId] = tokenId;
    }

    function supportsInterface(bytes4 interfaceId) public view override(ERC721URIStorage,AccessControl) returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}