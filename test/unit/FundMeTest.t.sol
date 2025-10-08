// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {FundMe} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";

contract FundMeTest is Test {
    FundMe fundMe;

    address SENDER_ADDRESS = makeAddr("sender");
    uint256 constant AMT_TO_SEND = 0.1 ether;
    uint256 constant STARTING_BALANCE = 10 ether;

    function setUp() external {
        DeployFundMe deployFundMe = new DeployFundMe();
        fundMe = deployFundMe.run();
        vm.deal(SENDER_ADDRESS, STARTING_BALANCE);
    }

    function testMINIMUM_USD() external view {
        assertEq(fundMe.MINIMUM_USD(), 5e18);
    }


    function testOwnerIsMsgsender() external view {
        assertEq(fundMe.i_owner(), msg.sender);
    }

    function testGetversionAccuracy() public {
        uint256 version = fundMe.getVersion();
        assertEq(version, 4);
    }

    function testFundFailWithoutEnoughETH() public {
        vm.expectRevert();
        fundMe.fund();
    }

    function testAddressToAmountFunded() public {
        vm.prank(SENDER_ADDRESS);
        fundMe.fund{value: AMT_TO_SEND}();

        uint256 amountFunded = fundMe.getAddressToAmountFunded(SENDER_ADDRESS);
        assertEq(amountFunded, AMT_TO_SEND);
    }

    function testAddFunderToArrayOfFunders() public {
        vm.prank(SENDER_ADDRESS);
        fundMe.fund{value: AMT_TO_SEND}();

        assertEq(fundMe.getFunder(0), SENDER_ADDRESS);
    }

    modifier funded() {
        vm.prank(SENDER_ADDRESS);
        fundMe.fund{value: AMT_TO_SEND}();
        _;
    }

    function testOnlyOwnerCanWithdraw() public funded {
        vm.expectRevert();
        vm.prank(SENDER_ADDRESS);
        fundMe.withdraw();
    }

    function testWithdrawWithASingleOwner() public {
        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;
        uint256 endingFundMeBalance;
        uint256 endingOwnerBalance;

        vm.prank(fundMe.getOwner());
        fundMe.withdraw();

        endingFundMeBalance = address(fundMe).balance;
        endingOwnerBalance = fundMe.getOwner().balance;

        assertEq(endingFundMeBalance, 0);
        assertEq(startingFundMeBalance + startingOwnerBalance, endingOwnerBalance);
    }

    function testWithdrawFromMultipleFunders() public funded {
        uint8 numberOfFunders = 10;
        uint8 startingFunderIndex = 2;

        for(uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            hoax(address(i), STARTING_BALANCE);
            fundMe.fund{value: AMT_TO_SEND}();
        }

        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        vm.prank(fundMe.getOwner());
        fundMe.withdraw();

        uint256 endingFundMeBalance = address(fundMe).balance;
        uint256 endingOwnerBalance = fundMe.getOwner().balance;

        assertEq(endingFundMeBalance, 0);
        assertEq(startingFundMeBalance + startingOwnerBalance, endingOwnerBalance);
    }
}