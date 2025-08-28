// SPDX-License-Identifier: MIT

pragma solidity >=0.8.18 <0.9.0;
pragma experimental ABIEncoderV2;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Enumerable.sol";

contract KyuzosFriendsNft is Ownable, ERC721Enumerable {
    using Strings for uint256;

    string private baseURI;
    uint private tokenid;

    mapping (address => bool) public upgradeWhitelist;
    mapping (address => bool) public mintWhitelist;
    mapping (uint => uint) public nftGrades;
    mapping (uint => uint) public nftCategories;

    constructor(
        string memory name_, 
        string memory symbol_, 
        string memory baseUri_
    ) ERC721(name_, symbol_) Ownable(msg.sender) {
        setBaseURI(baseUri_);
        address[] memory users = new address[](1);
        users[0] = msg.sender;
        setMintWhitelist(users, true);
        setUpgradeWhitelist(users, true);
    }

    function tokenURI(uint256 tokenId) public view override(ERC721) returns (string memory) {
        return bytes(baseURI).length > 0 ? string(abi.encodePacked(baseURI, tokenId.toString())) : "";
    }
    
    function setBaseURI(string memory _newBaseURI) public onlyOwner {
        baseURI = _newBaseURI;
    }


    function setUpgradeWhitelist(address[] memory values, bool allowed) public onlyOwner {
        for (uint i = 0; i < values.length; ++i) {
            upgradeWhitelist[values[i]] = allowed;
        }
    }

    function setMintWhitelist(address[] memory values, bool allowed) public onlyOwner {
        for (uint i = 0; i < values.length; ++i) {
            mintWhitelist[values[i]] = allowed;
        }
    }

    function mint(address to, uint category, uint grade) public {
        require(mintWhitelist[msg.sender], "NEED_MINT_WHITELIST");
        tokenid = tokenid + 1;
        nftGrades[tokenid] = grade;
        nftCategories[tokenid] = category;
        _safeMint(to, tokenid);
    }

    function upgrade(uint id, uint category, uint grade) public {
        require(upgradeWhitelist[msg.sender], "NEED_UPGRADE_WHITELIST");
        require(id <= tokenid, "INVALID_ID");
        nftGrades[id] = grade;
        nftCategories[id] = category;
    }
}