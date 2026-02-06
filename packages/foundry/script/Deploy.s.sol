//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDVault } from "./DeployCLAWDVault.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDVault d = new DeployCLAWDVault(); d.run(); }
}
