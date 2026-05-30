// SPDX-License-Identifier: MIT
pragma solidity ^0.8.10;

interface IPool {
    function flashLoanSimple(address, address, uint256, bytes calldata, uint16) external;
}

interface ISwapRouter {
    struct ExactInputSingleParams {
        address tokenIn;
        address tokenOut;
        uint24 fee;
        address recipient;
        uint256 deadline;
        uint256 amountIn;
        uint256 amountOutMinimum;
        uint160 sqrtPriceLimitX96;
    }
    function exactInputSingle(ExactInputSingleParams calldata) external returns (uint256);
}

interface IERC20 {
    function transfer(address, uint256) external returns (bool);
    function balanceOf(address) external view returns (uint256);
    function approve(address, uint256) external returns (bool);
}

contract FlashLoanArbitrageV2 {
    address public owner;
    address public aavePool;

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    constructor(address _aavePool) {
        owner = msg.sender;
        aavePool = _aavePool;
    }

    struct ArbParams {
        address tokenA;
        address tokenB;
        uint24 feeComprar;
        uint24 feeVender;
        address routerComprar;
        address routerVender;
    }

    function executeFlashLoan(
        uint256 amount,
        address tokenA,
        address tokenB,
        uint24 feeComprar,
        uint24 feeVender,
        address routerComprar,
        address routerVender
    ) external onlyOwner {
        bytes memory params = abi.encode(
            ArbParams(tokenA, tokenB, feeComprar, feeVender, routerComprar, routerVender)
        );
        IPool(aavePool).flashLoanSimple(address(this), tokenA, amount, params, 0);
    }

    function executeOperation(
        address asset,
        uint256 amount,
        uint256 premium,
        address initiator,
        bytes calldata params
    ) external returns (bool) {
        ArbParams memory p = abi.decode(params, (ArbParams));
        uint256 totalDebt = amount + premium;

        IERC20(p.tokenA).approve(p.routerComprar, amount);
        uint256 tokenBOut = ISwapRouter(p.routerComprar).exactInputSingle(
            ISwapRouter.ExactInputSingleParams(
                p.tokenA, p.tokenB, p.feeComprar,
                address(this), block.timestamp, amount, 0, 0
            )
        );

        IERC20(p.tokenB).approve(p.routerVender, tokenBOut);
        uint256 tokenAOut = ISwapRouter(p.routerVender).exactInputSingle(
            ISwapRouter.ExactInputSingleParams(
                p.tokenB, p.tokenA, p.feeVender,
                address(this), block.timestamp, tokenBOut, totalDebt, 0
            )
        );

        require(tokenAOut >= totalDebt, "Sin beneficio");
        IERC20(asset).approve(aavePool, totalDebt);

        if (tokenAOut > totalDebt) {
            IERC20(asset).transfer(owner, tokenAOut - totalDebt);
        }

        return true;
    }

    function withdraw() external onlyOwner {
        payable(owner).transfer(address(this).balance);
    }

    function withdrawToken(address token) external onlyOwner {
        IERC20 t = IERC20(token);
        t.transfer(owner, t.balanceOf(address(this)));
    }

    receive() external payable {}
}
