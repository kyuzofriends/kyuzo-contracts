// SPDX-License-Identifier: MIT

pragma solidity >=0.4.22 <0.9.0;
pragma experimental ABIEncoderV2;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/IERC721Enumerable.sol";

contract ERC721Enumerator {
    function getTokenIds(address nft, address owner, uint startIdx, uint size) 
        public view returns (uint[] memory tokenids) 
    {
        IERC721 erc721 = IERC721(nft);
        uint balance = erc721.balanceOf(owner);
        uint count = balance - startIdx;
        if (count > size) {
            count = size;
        }
        tokenids = new uint[](count);
        for (uint i = startIdx; i < (startIdx + count); ++i) {
            uint tokenid = IERC721Enumerable(nft).tokenOfOwnerByIndex(owner, i);
            tokenids[i - startIdx] = tokenid;
        }
    }
}