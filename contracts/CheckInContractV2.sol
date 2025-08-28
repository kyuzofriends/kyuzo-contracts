// SPDX-License-Identifier: MIT

pragma solidity >=0.4.22 <0.9.0;
pragma experimental ABIEncoderV2;

contract CheckInContractV2 {
    event CheckInEvent(address user);

    function do_check_in() public {}

    function checkin() public {
        emit CheckInEvent(msg.sender);
    }
}