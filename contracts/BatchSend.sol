// SPDX-License-Identifier: MIT

pragma solidity >=0.4.22 <0.9.0;
pragma experimental ABIEncoderV2;

import "@openzeppelin/contracts/utils/Address.sol";
import "@openzeppelin/contracts/utils/math/Math.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract BatchSend {
    using SafeERC20 for IERC20;

    function sendToken(address coin, address[] memory users, uint[] memory amounts) public {
        require(users.length == amounts.length, "INVALID_ARG");

        for (uint i = 0;i < users.length; ++i) {
            IERC20(coin).safeTransferFrom(msg.sender, users[i], amounts[i]);
        }
    }

    function send(address[] memory users, uint[] memory amounts) public payable {
        require(users.length == amounts.length, "INVALID_ARG");

        uint total = 0;
        bool success = false;
        for (uint i = 0;i < users.length; ++i) {
            Address.sendValue(payable(users[i]), amounts[i]);
            (success, total) = Math.tryAdd(total, amounts[i]);
            require(success, "OVERFLOW");
        }

        require(total == msg.value, "NOT_ENOUGH_VALUE");
    }
}