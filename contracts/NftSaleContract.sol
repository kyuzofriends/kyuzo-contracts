// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/token/ERC721/utils/ERC721Holder.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import "./IFeeDistributor.sol";

contract NftSaleContract is Ownable, ERC721Holder, ReentrancyGuard {
    using SafeERC20 for IERC20;

    struct TokenSaleMeta {
        address nft;
        uint256 id;
        bool sale;
        uint256 price;
        address quote;
        address owner;
        uint256 timestamp;
    }
    
    IFeeDistributor public feeDistributor;
    uint public platformCommission;
    uint public freezeTime;

    mapping(address => mapping(uint256 => TokenSaleMeta)) public tokenSaleMeta;
    mapping(address => bool) public quoteWhitelist;

    event LogPurchased(address nft, uint256 indexed tokenid, address buyer, address seller, address quote, uint256 price);
    event LogTokenSale(address nft, uint256 indexed tokenid, address seller, bool sale, address quote, uint256 price);

    function _exists(address _nft, uint256 _tokenId) public view returns(bool) {
        return tokenSaleMeta[_nft][_tokenId].id != 0;
    }

    function setPlatformCommission(uint _commissionX1000, address _feeDistributor) public onlyOwner {
        platformCommission = _commissionX1000;
        feeDistributor = IFeeDistributor(_feeDistributor);
    }

    function setFreezeTime(uint value) public onlyOwner {
        freezeTime = value;
    }

    function purchaseTokenByErc20(address _nft, uint256 _tokenId) public nonReentrant {
        require(_exists(_nft, _tokenId), "nsp_token_no_exists");
        TokenSaleMeta memory meta = tokenSaleMeta[_nft][_tokenId];
        address quote = meta.quote;
        require(quote != address(0), "token_not_purchase_by_erc20");
                
        (uint soldValue, address tokenSeller) = purchaseToken(_nft, _tokenId, meta.price);

        IERC20 erc20 = IERC20(quote);
        uint commission;
        if (platformCommission > 0) {
            commission = SafeMath.mul(soldValue, platformCommission) / 1000;
            erc20.safeTransferFrom(msg.sender, address(feeDistributor), commission);
            feeDistributor.distributeVAT(commission, quote);
        }

        erc20.safeTransferFrom(msg.sender, tokenSeller, SafeMath.sub(soldValue, commission));

        emit LogPurchased(_nft, _tokenId, msg.sender, tokenSeller, quote, soldValue);
    }

    function purchaseTokenByEth(address _nft, uint256 _tokenId) public payable nonReentrant {
        require(_exists(_nft, _tokenId), "nsp_token_no_exists");
        TokenSaleMeta memory meta = tokenSaleMeta[_nft][_tokenId];
        address quote = meta.quote;
        require(quote == address(0),"quote exits!");
        (uint soldValue, address tokenSeller) = purchaseToken(_nft, _tokenId, msg.value);

        uint commission;
        if (platformCommission > 0) {
            commission = SafeMath.mul(soldValue, platformCommission) / 1000;
            feeDistributor.distributeVAT{value: commission}(commission, quote);
        }

        Address.sendValue(payable(tokenSeller), SafeMath.sub(soldValue, commission));
        
        emit LogPurchased(_nft, _tokenId, msg.sender, tokenSeller, address(0), soldValue);
    }

    function purchaseToken(address _nft, uint256 _tokenId, uint256 _value) private returns (uint soldValue, address tokenSeller) {
        TokenSaleMeta storage meta = tokenSaleMeta[_nft][_tokenId];
        IERC721 erc721 = IERC721(_nft);
        require(SafeMath.sub(block.timestamp, meta.timestamp) >= freezeTime, "freeze_time_not_meet");

        require(msg.sender != address(0) && msg.sender != erc721.ownerOf(_tokenId), "invalid_buyer");
        uint256 tokenPrice = meta.price;
        require(tokenPrice > 0, "zero_token_price");
        require(meta.sale, "vsc_purchaseToken_token_not_for_sale");

        uint256 buyer = 0;
        uint256 buyerShouldPay = SafeMath.add(tokenPrice, buyer);
        require(_value == buyerShouldPay, "purchase_value_not_enough");

        erc721.safeTransferFrom(address(this), msg.sender, _tokenId);
        meta.sale = false;
        soldValue = buyerShouldPay;
        tokenSeller = meta.owner;
        delete tokenSaleMeta[_nft][_tokenId];
    }

    function offload(address _nft, uint256 _tokenId) public {
        IERC721 erc721 = IERC721(_nft);
        require(erc721.ownerOf(_tokenId) != address(0), "No_Exists_Token");
        TokenSaleMeta storage meta = tokenSaleMeta[_nft][_tokenId];
        require(meta.id == _tokenId,"TokenSaleMeta not exists");
        address sender = _msgSender();
        require(sender == meta.owner || sender == owner(), "not_tokenowner_platform");
        erc721.safeTransferFrom(address(this), meta.owner, _tokenId);
        meta.sale = false;
        delete tokenSaleMeta[_nft][_tokenId];
        emit LogTokenSale(_nft, _tokenId, sender, false, address(0), 0);
    }

    function setQuoteWhitelist(address[] memory _quotes, bool _allowed) public onlyOwner {
        for (uint i = 0; i < _quotes.length; ++i) {
            quoteWhitelist[_quotes[i]] = _allowed;
        }
    }

    function sale(address _nft, uint256 _tokenId, uint _price, address _quote) public {
        IERC721 erc721 = IERC721(_nft);
        address tokenOwner = erc721.ownerOf(_tokenId);
        require(tokenOwner == msg.sender, "Invalid_Owner");
        require(_price > 0, "Invalid_Price");
        require(quoteWhitelist[_quote], "Invalid_Quote");

        TokenSaleMeta storage meta = tokenSaleMeta[_nft][_tokenId];
        meta.nft = _nft;
        meta.id = _tokenId;
        meta.price = _price;
        meta.quote = _quote;
        meta.sale = true;
        meta.owner = tokenOwner;
        meta.timestamp = block.timestamp;
        
        erc721.safeTransferFrom(msg.sender, address(this), _tokenId);
        emit LogTokenSale(_nft, _tokenId, tokenOwner, true, _quote, _price);
    }

    function transfer(address _nft, address _to, uint256 _tokenId) public onlyOwner {
        IERC721 erc721 = IERC721(_nft);
        erc721.safeTransferFrom(address(this), _to, _tokenId);
    }
}