// SPDX-License-Identifier: MIT

pragma solidity >=0.4.22 <0.9.0;

interface IFeeDistributor {
    function distributeVAT(uint msgValue, address quote) external payable;

    function distributeTax(uint msgValue, address quote) external payable;
    
    function distributeFine(uint msgValue, address quote) external payable; 
}